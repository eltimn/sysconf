{
  config,
  lib,
  osConfig,
  pkgs,
  ...
}:
let
  cfg = config.sysconf.programs.backup;
  settings = osConfig.sysconf.settings;
in
{
  options.sysconf.programs.backup = {
    enable = lib.mkEnableOption "backup";
    backupPaths = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      description = "List of paths to backup.";
    };
    repo = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = settings.borgRepo;
      description = "The Borg repository to use for backups.";
    };
    passwordPath = lib.mkOption {
      type = lib.types.str;
      description = "Path to the password file.";
    };
  };

  config = lib.mkIf cfg.enable {
    sysconf.services.notify.enable = true;
    home.packages = [ pkgs.borgmatic ];

    programs.borgmatic = {
      enable = true;
      backups = {
        main = {
          location.excludeHomeManagerSymlinks = true;
          settings = {
            source_directories = cfg.backupPaths;
            repositories = [
              { path = cfg.repo; }
            ];
            exclude_caches = true;
            exclude_patterns = [
              "/home/*/.cache"
              ".nix-profile"
              "node_modules"
            ];
            encryption_passcommand = "${pkgs.coreutils-full}/bin/cat ${cfg.passwordPath}";
            compression = "auto,zstd";
            archive_name_format = "{hostname}-{now:%Y-%m-%d-%H%M%S}";
            keep_daily = 7;
            keep_weekly = 4;
            keep_monthly = 6;
          };
        };
      };
    };

    services.borgmatic = {
      enable = true;
      frequency = "daily";
    };

    systemd.user.services.borgmatic = {
      Unit = {
        OnFailure = "notify@%i.service";
      };
      Service = {
        ExecStartPre = lib.mkForce [ ]; # Remove the 3 minute sleep
        ExecStart = lib.mkForce [
          "" # Clear the existing ExecStart
          ''
            ${pkgs.borgmatic}/bin/borgmatic \
              --verbosity 1 \
              --syslog-verbosity 0
          ''
        ];
      };
    };
  };
}
