{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.sysconf.programs.zen-browser;

  pinnedExtensions = with pkgs.firefox-addons; [
    bitwarden
    floccus
    tranquility-1
  ];

  menuExtensions = with pkgs.firefox-addons; [
    privacy-badger
    pwas-for-firefox
    # video-downloadhelper
  ];

  syncZenThemeScript = pkgs.writeShellScriptBin "sync-zen-theme" ''
    # This script will run when darkman detects a theme change and will update the zen-browser theme accordingly.
    THEME_MODE="$1"

    # check if the theme mode is valid
    if [[ "$THEME_MODE" != "dark" && "$THEME_MODE" != "light" ]]; then
      echo "Invalid theme mode: $THEME_MODE"
      exit 1
    fi

    # Create symlinks for zen-browser userChrome and userContent CSS files based on the current theme
    ln -sf "${config.home.homeDirectory}/.config/zen/themes/userChrome-$THEME_MODE.css" "${config.home.homeDirectory}/.config/zen/themes/userChrome.css"
    ln -sf "${config.home.homeDirectory}/.config/zen/themes/userContent-$THEME_MODE.css" "${config.home.homeDirectory}/.config/zen/themes/userContent.css"
  '';
in
{
  imports = [
    ./xdg.nix
    inputs.zen-browser.homeModules.beta
  ];

  options.sysconf.programs.zen-browser = {
    enable = lib.mkEnableOption "zen-browser configuration";

    profileName = lib.mkOption {
      type = lib.types.str;
      default = "default";
      description = "Name of the zen-browser profile to configure.";
    };

    extensions = lib.mkOption {
      type = lib.types.listOf lib.types.package;
      default = [ ];
      description = "List of Firefox extensions to install.";
      example = lib.literalExpression "with pkgs.firefox-addons; [ ublock-origin privacy-badger ]";
    };

    settings = lib.mkOption {
      type = lib.types.attrsOf (
        lib.types.oneOf [
          lib.types.bool
          lib.types.str
          lib.types.int
        ]
      );
      default = { };
      description = "Preferences to set in zen-browser.";
      example = {
        "browser.shell.checkDefaultBrowser" = false;
        "browser.startup.homepage" = "about:blank";
        "sidebar.verticalTabs" = true;
      };
    };

    userChrome = lib.mkOption {
      type = lib.types.lines;
      default = ''@import "${config.home.homeDirectory}/.config/zen/themes/userChrome.css";'';
      description = "Custom CSS for zen-browser UI customization.";
    };

    userContent = lib.mkOption {
      type = lib.types.lines;
      default = ''@import "${config.home.homeDirectory}/.config/zen/themes/userContent.css";'';
      description = "Custom CSS for zen-browser UI customization.";
    };

    policies = lib.mkOption {
      type = lib.types.attrs;
      default = { };
      description = "Enterprise policies to apply to zen-browser.";
      example = {
        DisableAppUpdate = true;
        DisableTelemetry = true;
        DisablePocket = true;
      };
    };
  };

  config = lib.mkIf cfg.enable {
    programs.zen-browser = {
      enable = true;
      languagePacks = [ "en-US" ];
      policies = {
        DisableAppUpdate = true;
        DisableTelemetry = true;
        DisablePocket = true;
        DontCheckDefaultBrowser = true;
        FirefoxHome = {
          Search = true;
          TopSites = false;
          Highlights = false;
          Pocket = false;
          Snippets = false;
        };
      }
      // cfg.policies;

      profiles.${cfg.profileName} = {
        search = import ./search.nix { inherit pkgs; };

        extensions.packages = pinnedExtensions ++ menuExtensions ++ cfg.extensions;
        extensionButtons = {
          "nav-bar" = map (addon: addon.addonId) pinnedExtensions;
          "unified-extensions-area" = map (addon: addon.addonId) menuExtensions;
        };

        settings = {
          # Basic settings
          "toolkit.legacyUserProfileCustomizations.stylesheets" = true;
          "browser.shell.checkDefaultBrowser" = false;
          "browser.startup.homepage" = "about:blank";
          "browser.tabs.warnOnClose" = false;
          "browser.toolbars.bookmarks.visibility" = "always";
          "sidebar.verticalTabs" = true;
          "widget.gtk.libadwaita-colors.enabled" = false;
          "zen.tabs.show-newtab-vertical" = false;
          "zen.theme.hide-unified-extensions-button" = false;
          "zen.view.sidebar-expanded" = true;
          "zen.view.use-single-toolbar" = false;
          "browser.newtabpage.activity-stream.showSponsored" = false;
          "browser.newtabpage.activity-stream.showSponsoredTopSites" = false;

          # Extension auto-enable
          "extensions.autoDisableScopes" = 0;

          # Privacy settings
          "browser.safebrowsing.downloads.remote.enabled" = false;
          "privacy.trackingprotection.enabled" = true;
          "dom.security.https_only_mode" = true;

          # Disable telemetry and data collection
          "browser.ping-centre.telemetry" = false;
          "datareporting.healthreport.uploadEnabled" = false;
          "datareporting.policy.dataSubmissionEnabled" = false;
          "toolkit.telemetry.archive.enabled" = false;
          "toolkit.telemetry.bhrPing.enabled" = false;
          "toolkit.telemetry.coverage.opt-out" = true;
          "toolkit.telemetry.enabled" = false;
          "toolkit.telemetry.firstShutdownPing.enabled" = false;
          "toolkit.telemetry.newProfilePing.enabled" = false;
          "toolkit.telemetry.server" = "data:,";
          "toolkit.telemetry.shutdownPingSender.enabled" = false;
          "toolkit.telemetry.unified" = false;
          "toolkit.telemetry.updatePing.enabled" = false;

          # Disable Firefox studies
          "app.shield.optoutstudies.enabled" = false;
          "app.normandy.enabled" = false;

        }
        // cfg.settings;
      };
    };

    home.packages = [ syncZenThemeScript ];

    xdg.configFile = {
      "zen/${cfg.profileName}/chrome/userChrome.css".text = cfg.userChrome;
      "zen/${cfg.profileName}/chrome/userContent.css".text = cfg.userContent;
      "zen/themes/userChrome-dark.css".source = ./files/userChrome-dark.css;
      "zen/themes/userContent-dark.css".source = ./files/userContent-dark.css;
      # Leave these blank and use the default light theme.
      "zen/themes/userChrome-light.css".text = "";
      "zen/themes/userContent-light.css".text = "";
    };

    sysconf.desktop.themeHandlers.zen-browser = syncZenThemeScript;
  };
}
