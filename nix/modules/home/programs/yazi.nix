{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.sysconf.programs.yazi;
in
{
  options.sysconf.programs.yazi = {
    enable = lib.mkEnableOption "yazi";
  };

  config = lib.mkIf cfg.enable {
    programs.yazi = {
      enable = true;
      enableZshIntegration = true;
      shellWrapperName = "y";
      settings = {
        mgr = {
          sort_dir_first = true;
        };
        opener = {
          marktext = [
            {
              run = ''marktext "$@"'';
              orphan = true;
              desc = "Open with MarkText";
            }
          ];
          zathura = [
            {
              run = ''zathura "$@"'';
              orphan = true;
              desc = "Open with Zathura";
            }
          ];
          zed = [
            {
              run = ''zeditor "$@"'';
              orphan = true;
              desc = "Open with Zed";
            }
          ];
        };
        open = {
          prepend_rules = [
            # Preserve the VFS download rule
            {
              mime = "vfs/{absent,stale}";
              use = "download";
            }
            {
              url = "*.pdf";
              use = "zathura";
            }
            {
              url = "*.md";
              use = [
                "marktext"
                "zed"
              ];
            }
          ];
        };
      };

      plugins = {
        chmod = pkgs.yaziPlugins.chmod;
        full-border = pkgs.yaziPlugins.full-border;
        toggle-pane = pkgs.yaziPlugins.toggle-pane;
        mount = pkgs.yaziPlugins.mount;
        ouch = pkgs.yaziPlugins.ouch;
      };

      keymap = {
        mgr.prepend_keymap = [
          {
            on = "M";
            run = "plugin mount";
          }
          {
            on = "C";
            run = "plugin ouch";
            desc = "Compress with ouch";
          }
        ];
      };

      initLua = ''
        require("full-border"):setup()
      '';
    };
  };
}
