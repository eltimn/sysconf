{
  config,
  osConfig,
  pkgs,
  ...
}:
{

  imports = [
    ../../modules/home/desktop
  ];

  # git secrets
  sops.secrets."git/github" = { };
  sops.secrets."git/user" = { };

  # The User and Path it manages
  home = {
    username = "nelly";
    homeDirectory = "/home/nelly";
    stateVersion = "23.11";

    # Packages that should be installed to the user profile.
    packages = with pkgs; [
      # git-worktree-runner
      system76-firmware
    ];

    # List of extra paths to include in the user profile.
    sessionPath = [
      "$HOME/bin"
      "$HOME/go/bin"
    ];

    # List of environment variables.
    sessionVariables = {
      EDITOR = osConfig.sysconf.users.nelly.envEditor;
      VISUAL = osConfig.sysconf.users.nelly.envEditor;
      COSMIC_DATA_CONTROL_ENABLED = 1;
    };

    # some files
    file = {
      ".config/borg/backup_dirs".text = "export BACKUP_DIRS='Documents Notes code secret-cipher sysconf'";
      # autostart files (run on login)
      ".config/autostart/filen.desktop".source = ./files/filen.desktop;
      ".config/autostart/mount-secret.desktop".source = ./files/mount-secret.desktop;
    };
  };

  # Packages that are installed as programs also allow for configuration.
  programs = {
    # Let Home Manager manage itself
    home-manager.enable = true;
  };

  # Enable sysconf modules
  sysconf = {
    desktop = {
      cosmic.primaryMonitor = null; # so the panel and dock appear on all connected displays. The shared default targets HDMI-A-1, which can leave the laptop without a panel when undocked.
      rofi.enableClipboardHistory = true; # so COSMIC’s configured Ctrl+Alt+H shortcut can launch rofi-cliphist.
    };

    programs = {
      claude.enable = true;
      nodejs.enable = true;

      git = {
        githubIncludePath = config.sops.secrets."git/github".path;
        userIncludePath = config.sops.secrets."git/user".path;
      };

      zen-browser = {
        enable = true;
        profileName = "nelly";
      };
    };
  };
}
