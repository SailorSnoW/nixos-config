{
  lib,
  pkgs,
  ...
}:
let
  # Resolve NVIDIA Vulkan & EGL ICD JSONs to canonical /nix/store paths exclusively for Firefox.
  # Firefox 162's sandboxed RDD process allows /nix/store and VK_DRIVER_FILES, but blocks
  # /run/opengl-driver/share; setting these lets native Vulkan Video decoding run inside the
  # active RDD seccomp sandbox without needing MOZ_DISABLE_RDD_SANDBOX=1.
  wrapVulkanIcd =
    drv:
    (drv.overrideAttrs (old: {
      makeWrapperArgs = (old.makeWrapperArgs or [ ]) ++ [
        "--run"
        ''
          if [ -z "''${VK_DRIVER_FILES:-}" ] && [ -e /run/opengl-driver/share/vulkan/icd.d/nvidia_icd.json ]; then
            export VK_DRIVER_FILES="$(${pkgs.coreutils}/bin/realpath /run/opengl-driver/share/vulkan/icd.d/nvidia_icd.json)"
          fi
          if [ -z "''${__EGL_VENDOR_LIBRARY_FILENAMES:-}" ] && [ -e /run/opengl-driver/share/glvnd/egl_vendor.d/10_nvidia.json ]; then
            export __EGL_VENDOR_LIBRARY_FILENAMES="$(${pkgs.coreutils}/bin/realpath /run/opengl-driver/share/glvnd/egl_vendor.d/10_nvidia.json)"
          fi
        ''
      ];
    }))
    // {
      override = lib.mirrorFunctionArgs drv.override (args: wrapVulkanIcd (drv.override args));
    };
in
{
  programs.firefox = {
    enable = true;
    package = wrapVulkanIcd pkgs.firefox;

    # French UI language pack (matches system fr_FR.UTF-8 locale)
    languagePacks = [ "fr" ];

    policies = {
      # Managed by NixOS / Home Manager
      DisableAppUpdate = true;
      DontCheckDefaultBrowser = true;
      OverrideFirstRunPage = "";
      OverridePostUpdatePage = "";

      # Privacy & telemetry cleanup
      DisableTelemetry = true;
      DisableFirefoxStudies = true;
      DisablePocket = true;

      # Password & form management delegated to Proton Pass
      OfferToSaveLogins = false;
      AutofillAddressEnabled = false;
      AutofillCreditCardEnabled = false;

      # Disable Mozilla AI clutter while keeping private on-device Translations available
      AIControls = {
        Default = {
          Value = "blocked";
          Locked = false;
        };
        Translations = {
          Value = "available";
          Locked = false;
        };
      };

      GenerativeAI = {
        Enabled = false;
        Chatbot = false;
        LinkPreviews = false;
        TabGroups = false;
        SmartWindow = false;
        Locked = false;
      };

      UserMessaging = {
        ExtensionRecommendations = false;
        FeatureRecommendations = false;
        UrlbarInterventions = false;
        SkipOnboarding = true;
        MoreFromMozilla = false;
        FirefoxLabs = false;
        Locked = false;
      };

      # Clean Rosé Pine New Tab (search + personal shortcuts only, no sponsors/stories/widgets)
      FirefoxHome = {
        Search = true;
        TopSites = true;
        SponsoredTopSites = false;
        Highlights = false;
        Pocket = false;
        Stories = false;
        SponsoredPocket = false;
        SponsoredStories = false;
        Weather = false;
        Widgets = {
          Enabled = false;
        };
        Locked = false;
      };

      FirefoxSuggest = {
        WebSuggestions = false;
        SponsoredSuggestions = false;
        OnlineEnabled = false;
        Locked = false;
      };

      # Clean built-in search clutter & add NixOS / Dev quick search aliases (keeps default engine editable)
      SearchEngines = {
        PreventInstalls = false;
        Remove = [
          "Bing"
          "eBay"
        ];
        Add = [
          {
            Name = "NixOS Packages";
            Alias = "@np";
            Description = "Search nixpkgs (nixos-unstable)";
            Method = "GET";
            URLTemplate = "https://search.nixos.org/packages?channel=unstable&query={searchTerms}";
            IconURL = "https://nixos.org/favicon.png";
          }
          {
            Name = "NixOS Options";
            Alias = "@no";
            Description = "Search NixOS options (nixos-unstable)";
            Method = "GET";
            URLTemplate = "https://search.nixos.org/options?channel=unstable&query={searchTerms}";
            IconURL = "https://nixos.org/favicon.png";
          }
          {
            Name = "Home Manager Options";
            Alias = "@hm";
            Description = "Search Home Manager options";
            Method = "GET";
            URLTemplate = "https://home-manager-options.extranix.com/?query={searchTerms}&release=master";
            IconURL = "https://nixos.org/favicon.png";
          }
          {
            Name = "GitHub";
            Alias = "@gh";
            Description = "Search GitHub repositories and code";
            Method = "GET";
            URLTemplate = "https://github.com/search?q={searchTerms}";
            IconURL = "https://github.com/favicon.ico";
          }
        ];
      };

      # Declarative extensions (normal_installed keeps AMO auto-updates & user configurability)
      ExtensionSettings = {
        "uBlock0@raymondhill.net" = {
          installation_mode = "normal_installed";
          install_url = "https://addons.mozilla.org/firefox/downloads/latest/ublock-origin/latest.xpi";
          default_area = "navbar";
          private_browsing = true;
        };
        "78272b6fa58f4a1abaac99321d503a20@proton.me" = {
          installation_mode = "normal_installed";
          install_url = "https://addons.mozilla.org/firefox/downloads/latest/proton-pass/latest.xpi";
          default_area = "navbar";
          private_browsing = true;
        };
        "fr-dicollecte@dictionaries.addons.mozilla.org" = {
          installation_mode = "normal_installed";
          install_url = "https://addons.mozilla.org/firefox/downloads/latest/dictionnaire-fran%C3%A7ais1/latest.xpi";
        };
      };
    };

    # Targets the existing profile (`~/.config/mozilla/firefox/60mq8cn5.default`) to preserve all data
    profiles.default = {
      id = 0;
      name = "default";
      path = "60mq8cn5.default";
      isDefault = true;

      userChrome = ./userChrome.css;
      userContent = ./userContent.css;

      settings = {
        # --- Theme & Live Darkman Switching (Rosé Pine Moon <-> Dawn) ---
        "toolkit.legacyUserProfileCustomizations.stylesheets" = true;
        "svg.context-properties.content.enabled" = true;
        "extensions.activeThemeID" = "default-theme@mozilla.org";
        "layout.css.prefers-color-scheme.content-override" = 2; # Follow OS / darkman portal scheme

        # --- Native Vertical Tabs & Clean Collapsible Sidebar ---
        "sidebar.revamp" = true;
        "sidebar.verticalTabs" = true;
        "sidebar.position_start" = true;
        "sidebar.visibility" = "always-show";
        "sidebar.animation.enabled" = true;
        "sidebar.main.tools" = "history,bookmarks,syncedtabs";
        "sidebar.verticalTabs.dragToPinPromo.dismissed" = true;
        "browser.tabs.inTitlebar" = 1;
        "browser.toolbars.bookmarks.visibility" = "newtab";

        # --- Session, New Tab & Everyday UX ---
        "browser.startup.page" = 3; # Restore previous session
        "browser.tabs.closeWindowWithLastTab" = false;
        "browser.tabs.loadInBackground" = true;
        "browser.bookmarks.openInTabClosesMenu" = false;
        "browser.aboutConfig.showWarning" = false;
        "browser.download.useDownloadDir" = true;
        "browser.download.always_ask_before_handling_new_types" = true;
        "middlemouse.paste" = false;
        "general.autoScroll" = true;
        "media.videocontrols.picture-in-picture.video-toggle.enabled" = true;

        # New Tab cleanup (mirrors FirefoxHome policy in user.js)
        "browser.newtabpage.activity-stream.showSearch" = true;
        "browser.newtabpage.activity-stream.feeds.topsites" = true;
        "browser.newtabpage.activity-stream.topSitesRows" = 2;
        "browser.newtabpage.activity-stream.showSponsored" = false;
        "browser.newtabpage.activity-stream.showSponsoredTopSites" = false;
        "browser.newtabpage.activity-stream.showSponsoredCheckboxes" = false;
        "browser.newtabpage.activity-stream.feeds.section.topstories" = false;
        "browser.newtabpage.activity-stream.feeds.section.highlights" = false;
        "browser.newtabpage.activity-stream.showWeather" = false;
        "browser.newtabpage.activity-stream.asrouter.userprefs.cfr.addons" = false;
        "browser.newtabpage.activity-stream.asrouter.userprefs.cfr.features" = false;

        # --- Privacy, Debloat & Proton Pass Integration ---
        "dom.security.https_only_mode" = true;
        "browser.contentblocking.category" = "strict";
        "privacy.globalprivacycontrol.enabled" = true;
        "privacy.trackingprotection.enabled" = true;
        "privacy.trackingprotection.socialtracking.enabled" = true;
        "privacy.query_stripping.enabled" = true;
        "privacy.query_stripping.enabled.pbmode" = true;
        "media.peerconnection.ice.default_address_only" = true;
        "media.peerconnection.ice.no_host" = true;

        "signon.rememberSignons" = false;
        "signon.autofillForms" = false;
        "signon.generation.enabled" = false;
        "extensions.formautofill.addresses.enabled" = false;
        "extensions.formautofill.creditCards.enabled" = false;

        "browser.urlbar.suggest.quicksuggest.sponsored" = false;
        "browser.urlbar.suggest.quicksuggest.nonsponsored" = false;
        "browser.urlbar.trending.featureGate" = false;
        "browser.urlbar.addons.featureGate" = false;
        "browser.urlbar.mdn.featureGate" = false;
        "browser.urlbar.pocket.featureGate" = false;
        "browser.urlbar.weather.featureGate" = false;
        "browser.urlbar.yelp.featureGate" = false;

        "browser.ml.enable" = false;
        "browser.ml.chat.enabled" = false;
        "browser.ml.linkPreview.enabled" = false;
        "browser.tabs.groups.smart.enabled" = false;
        "extensions.pocket.enabled" = false;
        "browser.discovery.enabled" = false;

        "datareporting.healthreport.uploadEnabled" = false;
        "datareporting.policy.dataSubmissionEnabled" = false;
        "datareporting.usage.uploadEnabled" = false;
        "toolkit.telemetry.enabled" = false;
        "toolkit.telemetry.unified" = false;
        "toolkit.telemetry.archive.enabled" = false;
        "browser.ping-centre.telemetry" = false;
        "app.shield.optoutstudies.enabled" = false;
        "app.normandy.enabled" = false;
        "breakpad.reportURL" = "";
        "browser.tabs.crashReporting.sendReport" = false;

        # --- Wayland, XDG Portals, GPU WebRender & sandboxed Vulkan Video (RTX 2060) ---
        "gfx.webrender.all" = true;
        "widget.dmabuf.force-enabled" = true;
        # Explicitly disable legacy VA-API force-enable (nvidia-vaapi-driver requires disabling
        # the RDD sandbox) so stale prefs.js values do not trigger blocked VA-API init attempts.
        "media.hardware-video-decoding.force-enabled" = false;
        # Native Vulkan Video decoding (Firefox 153+, NVIDIA 595+, FFmpeg 9) runs inside the
        # active RDD seccomp sandbox (H.264 for Twitch, VP9 for YouTube, HEVC on RTX 2060).
        "media.hardware-video-decoding-vulkan.enabled" = true;
        "media.hardware-video-decoding-vulkan.force-enabled" = true;
        "media.hardware-video-decoding-vulkan.direct-export.enabled" = true;
        # Turing (RTX 2060) lacks hardware AV1 decode: prefer hardware-decoded VP9/H.264
        "media.av1.enabled" = false;

        # Spring-based smooth scrolling (great on 165Hz DP-1)
        "general.smoothScroll" = true;
        "general.smoothScroll.msdPhysics.enabled" = true;

        # Native Nautilus FileChooser & darkman color-scheme via XDG Desktop Portals
        "widget.use-xdg-desktop-portal.file-picker" = 1;
        "widget.use-xdg-desktop-portal.mime-handler" = 1;
        "widget.use-xdg-desktop-portal.settings" = 1;

        # --- System Typography & French Locale ---
        "font.default.x-western" = "sans-serif";
        "font.name.sans-serif.x-western" = "Inter";
        "font.name.serif.x-western" = "Noto Serif";
        "font.name.monospace.x-western" = "FiraCode Nerd Font Mono Ret";
        "font.size.monospace.x-western" = 13;

        "intl.locale.requested" = "fr,en-US";
        "intl.accept_languages" = "fr-fr,fr,en-us,en";
        "spellchecker.dictionary" = "fr";
      };
    };
  };
}
