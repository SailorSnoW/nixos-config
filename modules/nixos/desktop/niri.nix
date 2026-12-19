{
  outputs,
  pkgs,
  ...
}:
{
  services = {
    displayManager.defaultSession = "niri";

    # System services required by Noctalia v5, SDDM avatars, and Nautilus (Trash, MTP, removable media)
    # (NetworkManager and Bluetooth are enabled in networking.nix & audio.nix)
    upower.enable = true;
    power-profiles-daemon.enable = true;
    accounts-daemon.enable = true;
    gvfs.enable = true; # Also enables udisks2 and FUSE
  };

  programs = {
    # Niri scrollable-tiling Wayland compositor
    # Also enables polkit, dconf, gnome-keyring, xdg-desktop-portal-gnome & xdg-desktop-portal-gtk
    niri = {
      enable = true;
      useNautilus = true; # Official Niri default: Nautilus FileChooser via xdg-desktop-portal-gnome
    };

    dconf.enable = true;

    # Enable GTK applications to load SVG & WebP images (e.g. rose-pine-icon-theme, previews)
    gdk-pixbuf.modulePackages = [
      pkgs.librsvg
      pkgs.webp-pixbuf-loader
    ];
  };

  xdg = {
    # Fallback XDG portal for non-Niri contexts (`programs.niri` manages `xdg.portal.config.niri`)
    portal.config.common.default = [ "gtk" ];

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
      # Native on-demand X11 support for Niri (Steam, Proton, Ghidra, etc.)
      xwayland-satellite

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

      # System-wide Rosé Pine icons & cursors (visible to SDDM, GTK, Niri, and XWayland)
      rose-pine-icon-theme
      rose-pine-cursor

      # Lightweight desktop utilities
      libnotify
      playerctl
    ];
  };
}
