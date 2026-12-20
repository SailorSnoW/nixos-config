{
  inputs,
  outputs,
  pkgs,
  ...
}:
{
  imports = [
    inputs.umbriel.nixosModules.default
  ];

  # Official Noctalia / Umbriel binary cache (avoids local C++/wlroots rebuilds)
  nix.settings = {
    extra-substituters = [ "https://noctalia.cachix.org" ];
    extra-trusted-public-keys = [
      "noctalia.cachix.org-1:pCOR47nnMEo5thcxNDtzWpOxNFQsBRglJzxWPp3dkU4="
    ];
  };

  services = {
    displayManager.defaultSession = "umbriel";

    # Keep GNOME Keyring enabled and PAM-unlocked via SDDM (required by Proton Mail Bridge & libsecret)
    gnome.gnome-keyring.enable = true;

    # Required for xdg-desktop-portal-gnome's Nautilus FileChooser
    dbus.packages = [ pkgs.nautilus ];

    # System services required by Noctalia v5, SDDM avatars, and Nautilus (Trash, MTP, removable media)
    # (NetworkManager and Bluetooth are enabled in networking.nix & audio.nix)
    upower.enable = true;
    power-profiles-daemon.enable = true;
    accounts-daemon.enable = true;
    gvfs.enable = true; # Also enables udisks2 and FUSE
  };

  programs = {
    # Umbriel Wayland compositor (also enables polkit, dconf, graphical-desktop,
    # native on-demand XWayland, SDDM session, and xdg-desktop-portal-umbriel)
    umbriel.enable = true;

    dconf.enable = true;

    # Enable GTK applications to load SVG & WebP images (e.g. rose-pine-icon-theme, previews)
    gdk-pixbuf.modulePackages = [
      pkgs.librsvg
      pkgs.webp-pixbuf-loader
    ];
  };

  xdg = {
    portal = {
      # Keep Nautilus FileChooser alongside xdg-desktop-portal-umbriel & xdg-desktop-portal-gtk
      extraPortals = [ pkgs.xdg-desktop-portal-gnome ];

      config = {
        common.default = [ "gtk" ];
        umbriel = {
          default = [
            "umbriel"
            "gtk"
          ];
          "org.freedesktop.impl.portal.FileChooser" = [
            "gnome"
            "gtk"
          ];
          "org.freedesktop.impl.portal.Secret" = [ "gnome-keyring" ];
        };
      };
    };

    # System-wide fallback cursor theme (XWayland / SDDM / Wayland clients)
    icons.fallbackCursorThemes = [ outputs.lib.constants.theme.cursor.name ];
  };

  # Fallback Unicode & color emoji fonts for desktop apps
  fonts.packages = with pkgs; [
    noto-fonts
    noto-fonts-color-emoji
  ];

  environment = {
    # Ensure GTK themes & desktop thumbnailers are exposed under /run/current-system/sw/share
    pathsToLink = [
      "/share/themes"
      "/share/thumbnailers"
    ];

    # Native Wayland for Electron / Chromium apps (clean fractional scaling)
    sessionVariables.NIXOS_OZONE_WL = "1";

    systemPackages = with pkgs; [
      # Wayland clipboard utilities (wl-copy / wl-paste)
      wl-clipboard

      # GUI file manager & image viewer (GTK4/libadwaita; follow Noctalia Material 3 + darkman)
      nautilus
      loupe

      # Desktop thumbnailers for Nautilus (sandboxed Rust/Glycin images + FFmpeg video & audio cover art)
      glycin-thumbnailer
      ffmpegthumbnailer

      # Required by Noctalia v5 GTK3/GTK4 built-in templates (adw-gtk3 & adw-gtk3-dark)
      adw-gtk3

      # System-wide Rosé Pine icons & cursors (visible to SDDM, GTK, Umbriel, and XWayland)
      rose-pine-icon-theme
      rose-pine-cursor

      # Lightweight desktop utilities
      libnotify
      playerctl
    ];
  };
}
