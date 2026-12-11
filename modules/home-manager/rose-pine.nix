{
  config,
  lib,
  pkgs,
  ...
}:
{
  # Seed active symlink for btop so it always exists on first launch
  home.activation.initRosePineActiveThemes = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    mkdir -p "${config.xdg.configHome}/btop/themes"
    if [ ! -e "${config.xdg.configHome}/btop/themes/rose-pine-active.theme" ]; then
      ln -sfn "${config.xdg.configHome}/btop/themes/rose-pine-moon.theme" \
        "${config.xdg.configHome}/btop/themes/rose-pine-active.theme"
    fi
  '';

  # Automatic day/night switching at real astronomical sunrise & sunset (Paris)
  services.darkman = {
    enable = true;
    settings = {
      lat = 48.86;
      lng = 2.35;
      usegeoclue = false;
      dbusserver = true;
      # Let xdg-desktop-portal-gnome/gtk own the XDG Settings portal via dconf
      portal = false;
    };

    scripts = {
      rose-pine = ''
        mode="$1"
        if [ "$mode" = "light" ]; then
          icon_theme="rose-pine-dawn"
          gtk_theme="adw-gtk3"
          noctalia_wallpaper="$HOME/Pictures/Wallpapers/anime/light/anime-pastel.png"
          btop_theme="${config.xdg.configHome}/btop/themes/rose-pine-dawn.theme"
          portal_scheme="prefer-light"
        else
          icon_theme="rose-pine-moon"
          gtk_theme="adw-gtk3-dark"
          noctalia_wallpaper="$HOME/Pictures/Wallpapers/anime/dark/anime-dark.jpg"
          btop_theme="${config.xdg.configHome}/btop/themes/rose-pine-moon.theme"
          portal_scheme="prefer-dark"
        fi

        # 1. btop active theme symlink (always works, even headless/SSH)
        mkdir -p "${config.xdg.configHome}/btop/themes"
        ln -sfn "$btop_theme" "${config.xdg.configHome}/btop/themes/rose-pine-active.theme"
        ${pkgs.procps}/bin/pkill -USR2 btop 2>/dev/null || true

        # 2. GTK3 / GTK4 / libadwaita / dconf preferences
        ${pkgs.dconf}/bin/dconf write /org/gnome/desktop/interface/color-scheme "'$portal_scheme'" 2>/dev/null || true
        ${pkgs.dconf}/bin/dconf write /org/gnome/desktop/interface/gtk-theme "'$gtk_theme'" 2>/dev/null || true
        ${pkgs.dconf}/bin/dconf write /org/gnome/desktop/interface/icon-theme "'$icon_theme'" 2>/dev/null || true

        # 3. Niri + Noctalia v5 (when Noctalia session is active)
        if ${pkgs.procps}/bin/pgrep -u "$USER" -x noctalia >/dev/null 2>&1; then
          ${lib.optionalString (config.programs.noctalia.enable or false) ''
            ${lib.getExe config.programs.noctalia.package} msg theme-mode-set "$mode" 2>/dev/null || true
            ${lib.getExe config.programs.noctalia.package} msg wallpaper-set "$noctalia_wallpaper" 2>/dev/null || true
          ''}
        fi
      '';
    };
  };

  # Wait until the graphical Wayland session is up before darkman runs its initial switch
  systemd.user.services.darkman.Unit.After = [ "graphical-session.target" ];
}
