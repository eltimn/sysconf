# COSMIC Desktop Configuration
{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.sysconf.desktop.cosmic;
  cosmicLib = config.lib.cosmic;
  mkRaw = cosmicLib.mkRON "raw";

  toggleTheme = pkgs.writeShellScript "toggle-cosmic-theme" ''
    set -e
    exec 9>"$XDG_RUNTIME_DIR/cosmic-theme-toggle.lock"
    ${lib.getExe' pkgs.util-linux "flock"} 9

    case "$(get-theme-mode)" in
      dark) is_dark=false ;;
      light) is_dark=true ;;
      *) exit 1 ;;
    esac
    exec ${lib.getExe pkgs.cosmic-ext-ctl} write --component com.system76.CosmicTheme.Mode --entry is_dark "$is_dark"
  '';

  # Build output config based on primaryMonitor setting
  outputConfig =
    if cfg.primaryMonitor == null then
      cosmicLib.mkRON "enum" "All"
    else
      cosmicLib.mkRON "enum" {
        variant = "Name";
        value = [ cfg.primaryMonitor ];
      };
in
{
  imports = [
    ./dark-theme.nix
    ./light-theme.nix
    ./terminal.nix
    inputs.cosmic-manager.homeManagerModules.cosmic-manager
  ];

  options.sysconf.desktop.cosmic = {
    enable = lib.mkEnableOption "cosmic";
    # Use `cosmic-randr list` to see what's available.
    primaryMonitor = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = config.sysconf.desktop.monitors.primary;
      description = "The primary monitor for panels and dock (e.g., 'HDMI-A-1', 'eDP-1'). Set to null for all monitors.";
      example = "HDMI-A-1";
    };
  };

  config = lib.mkIf cfg.enable {
    # cosmic manager options
    wayland.desktopManager.cosmic = {
      # Enable COSMIC Desktop declarative configuration
      enable = true;

      # Panel and Dock configuration
      panels = [
        # Top Panel
        {
          name = "Panel";
          anchor = cosmicLib.mkRON "enum" "Top";
          anchor_gap = true;
          autohide = cosmicLib.mkRON "optional" null;
          background = cosmicLib.mkRON "enum" "Dark";
          expand_to_edges = true;
          margin = 0;
          opacity = mkRaw "1.0";
          output = outputConfig;
          plugins_center = cosmicLib.mkRON "optional" [
            "com.system76.CosmicAppletTime"
          ];
          plugins_wings = cosmicLib.mkRON "optional" (
            cosmicLib.mkRON "tuple" [
              [
                "com.system76.CosmicAppletWorkspaces"
              ]
              [
                "com.system76.CosmicAppletStatusArea"
                "com.system76.CosmicAppletTiling"
                "com.system76.CosmicAppletAudio"
                "com.system76.CosmicAppletNetwork"
                "com.system76.CosmicAppletNotifications"
                "com.system76.CosmicAppletPower"
              ]
            ]
          );
          size = cosmicLib.mkRON "enum" "XS";
        }
        # Left Dock
        {
          name = "Dock";
          anchor = cosmicLib.mkRON "enum" "Left";
          anchor_gap = false;
          autohide = cosmicLib.mkRON "optional" null;
          background = cosmicLib.mkRON "enum" "Dark";
          expand_to_edges = false;
          margin = 0;
          opacity = mkRaw "1.0";
          output = outputConfig;
          plugins_center = cosmicLib.mkRON "optional" [ ];
          plugins_wings = cosmicLib.mkRON "optional" (
            cosmicLib.mkRON "tuple" [
              [
                "com.system76.CosmicAppList"
                "com.system76.CosmicAppletMinimize"
              ]
              [ ]
            ]
          );
          size = cosmicLib.mkRON "enum" "M";
        }
      ];

      # Custom keyboard shortcuts
      shortcuts = [
        {
          key = "Ctrl+Alt+H";
          action = cosmicLib.mkRON "enum" {
            variant = "Spawn";
            value = [ "rofi-cliphist" ];
          };
          description = cosmicLib.mkRON "optional" "Clipboard manager";
        }
        {
          key = "Super+G";
          action = cosmicLib.mkRON "enum" {
            variant = "Spawn";
            value = [ "${toggleTheme}" ];
          };
          description = cosmicLib.mkRON "optional" "Toggle theme mode";
        }
      ];

      configFile."com.system76.CosmicTheme.Mode" = {
        version = 1;
        entries = {
          auto_switch = false;
        };
      };

      wallpapers = [
        {
          filter_by_theme = false;
          filter_method = cosmicLib.mkRON "enum" "Lanczos";
          output = "all";
          rotation_frequency = 600;
          sampling_method = cosmicLib.mkRON "enum" "Alphanumeric";
          scaling_mode = cosmicLib.mkRON "enum" "Zoom";
          source = cosmicLib.mkRON "enum" {
            value = [
              "${config.home.homeDirectory}/background-image"
            ];
            variant = "Path";
          };
        }
      ];
    };

    # Enable COSMIC Calculator
    programs.cosmic-ext-calculator.enable = true;

    home.packages = with pkgs; [
      cosmic-reader
    ];
  };
}
