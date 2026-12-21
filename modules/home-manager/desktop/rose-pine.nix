{
  config,
  lib,
  outputs,
  pkgs,
  ...
}:
let
  inherit (outputs.lib) constants;
  inherit (constants.theme) wallpapers;
  noctaliaEnabled = config.programs.noctalia.enable or false;
  btopThemes = "${config.xdg.configHome}/btop/themes";

  rosePineSwitch = pkgs.writeShellApplication {
    name = "rose-pine-switch";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.dconf
      pkgs.procps
    ]
    ++ lib.optional noctaliaEnabled (
      outputs.lib.mkNoctaliaMsg {
        inherit pkgs;
        noctalia = config.programs.noctalia.package;
      }
    );
    text = ''
      mode="''${1:-dark}"
      if [ "$mode" = "light" ]; then
        icon_theme="rose-pine-dawn"
        gtk_theme="adw-gtk3"
        noctalia_wallpaper="$HOME/${wallpapers.lightRel}"
        btop_theme="${btopThemes}/rose-pine-dawn.theme"
        portal_scheme="prefer-light"
      else
        icon_theme="rose-pine-moon"
        gtk_theme="adw-gtk3-dark"
        noctalia_wallpaper="$HOME/${wallpapers.darkRel}"
        btop_theme="${btopThemes}/rose-pine-moon.theme"
        portal_scheme="prefer-dark"
      fi

      # 1. btop active theme symlink (always works, even headless/SSH)
      mkdir -p "${btopThemes}"
      ln -sfn "$btop_theme" "${btopThemes}/rose-pine-active.theme"
      pkill -USR2 btop 2>/dev/null || true

      # 2. GTK3 / GTK4 / libadwaita / dconf preferences
      dconf write /org/gnome/desktop/interface/color-scheme "'$portal_scheme'" 2>/dev/null || true
      dconf write /org/gnome/desktop/interface/gtk-theme "'$gtk_theme'" 2>/dev/null || true
      dconf write /org/gnome/desktop/interface/icon-theme "'$icon_theme'" 2>/dev/null || true

      # 3. Umbriel + Noctalia v5 (skipped when no Noctalia instance is reachable)
      ${lib.optionalString noctaliaEnabled ''
        noctalia-msg theme-mode-set "$mode" 2>/dev/null || true
        noctalia-msg wallpaper-set "$noctalia_wallpaper" 2>/dev/null || true
      ''}
    '';
  };
in
{
  # Seed active symlink for btop so it always exists on first launch
  home.activation.initRosePineActiveThemes = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    mkdir -p "${btopThemes}"
    if [ ! -e "${btopThemes}/rose-pine-active.theme" ]; then
      ln -sfn "${btopThemes}/rose-pine-moon.theme" \
        "${btopThemes}/rose-pine-active.theme"
    fi
  '';

  # Automatic day/night switching at real astronomical sunrise & sunset
  services.darkman = {
    enable = true;
    settings = {
      inherit (constants.location) lat lng;
      usegeoclue = false;
      dbusserver = true;
      # Let xdg-desktop-portal-gnome/gtk own the XDG Settings portal via dconf
      portal = false;
    };

    scripts.rose-pine = ''
      exec ${lib.getExe rosePineSwitch} "$@"
    '';
  };

  # Wait until the graphical Wayland session is up before darkman runs its initial switch
  systemd.user.services.darkman.Unit.After = [ "graphical-session.target" ];
}
