{
  pkgs,
  ...
}:
let
  wallpaperMoon = pkgs.fetchurl {
    url = "https://raw.githubusercontent.com/rose-pine/wallpapers/5231136a4c03c027bad61f9a9d775f23feb1e5d9/illustration/leafy-moon.png";
    hash = "sha256-adxw9sKppsEs9IliLtmFpF54nrp6hr8/C0YkXxaZglU=";
  };

  sddmRosePine =
    (pkgs.sddm-astronaut.override {
      embeddedTheme = "astronaut";
      themeConfig = {
        # Display & Typography
        ScreenWidth = "2560";
        ScreenHeight = "1440";
        Font = "Montserrat";
        FontSize = "13";
        RoundCorners = "20";
        HourFormat = "HH:mm";
        DateFormat = "dddd d MMMM";

        # Background (Rosé Pine Moon leafy wallpaper)
        Background = "Backgrounds/rose-pine-moon.png";
        DimBackground = "0.15";
        CropBackground = "true";

        # Form styling
        PartialBlur = "true";
        BlurMax = "48";
        Blur = "1.5";
        HaveFormBackground = "true";
        FormPosition = "center";

        # Rosé Pine Moon palette
        HeaderTextColor = "#e0def4";
        DateTextColor = "#908caa";
        TimeTextColor = "#e0def4";

        FormBackgroundColor = "#232136";
        BackgroundColor = "#232136";
        DimBackgroundColor = "#232136";

        LoginFieldBackgroundColor = "#2a273f";
        PasswordFieldBackgroundColor = "#2a273f";
        LoginFieldTextColor = "#e0def4";
        PasswordFieldTextColor = "#e0def4";
        UserIconColor = "#c4a7e7";
        PasswordIconColor = "#c4a7e7";

        PlaceholderTextColor = "#908caa";
        WarningColor = "#eb6f92";

        LoginButtonTextColor = "#232136";
        LoginButtonBackgroundColor = "#c4a7e7";
        SystemButtonsIconsColor = "#e0def4";
        SessionButtonTextColor = "#e0def4";
        VirtualKeyboardButtonTextColor = "#e0def4";

        DropdownTextColor = "#e0def4";
        DropdownSelectedBackgroundColor = "#44415a";
        DropdownBackgroundColor = "#2a273f";

        HighlightTextColor = "#232136";
        HighlightBackgroundColor = "#ea9a97";
        HighlightBorderColor = "#c4a7e7";

        HoverUserIconColor = "#ea9a97";
        HoverPasswordIconColor = "#ea9a97";
        HoverSystemButtonsIconsColor = "#ea9a97";
        HoverSessionButtonTextColor = "#ea9a97";
        HoverVirtualKeyboardButtonTextColor = "#ea9a97";

        # Behavior
        ForceLastUser = "true";
        PasswordFocus = "true";
        HideCompletePassword = "true";
      };
    }).overrideAttrs
      (old: {
        postInstall = (old.postInstall or "") + ''
          mkdir -p $out/share/sddm/themes/sddm-astronaut-theme/Backgrounds
          chmod -R u+w $out/share/sddm/themes/sddm-astronaut-theme/Backgrounds
          cp ${wallpaperMoon} $out/share/sddm/themes/sddm-astronaut-theme/Backgrounds/rose-pine-moon.png
        '';
      });
in
{
  # SDDM Wayland (uses Weston compositor by default without KWin/Plasma)
  services.displayManager = {
    defaultSession = "niri";
    sddm = {
      enable = true;
      wayland.enable = true;
      theme = "sddm-astronaut-theme";
      extraPackages = [ sddmRosePine ];
      settings.Theme = {
        CursorTheme = "BreezeX-RosePine-Linux";
        CursorSize = 24;
      };
    };
  };

  # Niri 26.04 scrollable-tiling Wayland compositor
  # Also enables polkit, dconf, gnome-keyring, xdg-desktop-portal-gnome & xdg-desktop-portal-gtk
  programs.niri = {
    enable = true;
    useNautilus = true; # Official Niri default: Nautilus FileChooser via xdg-desktop-portal-gnome
  };

  programs.dconf.enable = true;
  # Firefox is managed declaratively via Home Manager (`outputs.homeModules.firefox`)
  # so user policies, extensions, vertical tabs & Rosé Pine CSS stay self-contained without
  # `/etc/firefox/policies/policies.json` shadowing Home Manager's wrapped policies.

  # Mail client (Thunderbird, Wayland-ready via MOZ_ENABLE_WAYLAND=1) + headless Proton Mail Bridge
  # Uses GNOME Keyring enabled by `programs.niri` and unlocked automatically by SDDM via PAM `login`.
  programs.thunderbird = {
    enable = true;
    languagePacks = [ "fr" ];
    preferences."intl.locale.requested" = "fr";
    preferencesStatus = "default";
  };

  services.protonmail-bridge = {
    enable = true;
    path = [
      pkgs.gnome-keyring
      pkgs.libsecret
    ];
  };

  systemd.user.services.protonmail-bridge = {
    partOf = [ "graphical-session.target" ];
    serviceConfig.RestartSec = 5;
  };

  # Enable GTK applications to load SVG icons (e.g. rose-pine-icon-theme)
  programs.gdk-pixbuf.modulePackages = [ pkgs.librsvg ];

  # System services required by Noctalia v5, SDDM avatars, and Nautilus (Trash, MTP, removable media)
  # (NetworkManager and Bluetooth are already enabled in networking.nix & audio.nix)
  services.upower.enable = true;
  services.power-profiles-daemon.enable = true;
  services.accounts-daemon.enable = true;
  services.gvfs.enable = true; # Also enables udisks2 and FUSE

  # Official Niri + NVIDIA mitigation: prevent EGL/GBM free buffer pool from bloating VRAM on RTX 2060 (6 Go)
  environment.etc."nvidia/nvidia-application-profiles-rc.d/50-limit-free-buffer-pool-in-wayland-compositors.json".text =
    builtins.toJSON {
      rules = [
        {
          pattern = {
            feature = "procname";
            matches = "niri";
          };
          profile = "Limit Free Buffer Pool On Wayland Compositors";
        }
      ];
      profiles = [
        {
          name = "Limit Free Buffer Pool On Wayland Compositors";
          settings = [
            {
              key = "GLVidHeapReuseRatio";
              value = 0;
            }
          ];
        }
      ];
    };

  # Fallback XDG portal for non-Niri contexts (`programs.niri` manages `xdg.portal.config.niri`)
  xdg.portal.config.common.default = [ "gtk" ];

  # System-wide fallback cursor theme (XWayland / SDDM / Wayland clients)
  xdg.icons.fallbackCursorThemes = [ "BreezeX-RosePine-Linux" ];

  # Ensure GTK themes (adw-gtk3 / adw-gtk3-dark) are exposed under /run/current-system/sw/share/themes
  environment.pathsToLink = [ "/share/themes" ];

  # Native Wayland for Electron / Chromium apps (clean fractional scaling)
  environment.sessionVariables.NIXOS_OZONE_WL = "1";

  # Fallback Unicode & color emoji fonts for desktop apps
  fonts.packages = with pkgs; [
    noto-fonts
    noto-fonts-color-emoji
  ];

  environment.systemPackages = with pkgs; [
    # Native on-demand X11 support for Niri (Steam, Proton, Ghidra, etc.)
    xwayland-satellite

    # Wayland clipboard utilities (wl-copy / wl-paste)
    wl-clipboard

    # GUI file manager (GTK4/libadwaita; follows Noctalia Material 3 + darkman)
    nautilus

    # Required by Noctalia v5 GTK3/GTK4 built-in templates (adw-gtk3 & adw-gtk3-dark)
    adw-gtk3

    # System-wide Rosé Pine SDDM theme, icons & cursors (visible to SDDM, GTK, Niri, and XWayland)
    sddmRosePine
    rose-pine-icon-theme
    rose-pine-cursor

    # Lightweight desktop utilities
    libnotify
    playerctl
  ];
}
