{
  outputs,
  ...
}:
let
  inherit (outputs.lib) constants;
  inherit (constants.theme) cursor;
in
{
  # Crisp RGB subpixel font rendering, default UI/monospace fonts & cursor for GTK3/GTK4/libadwaita
  # (keeps settings.ini writable for darkman / Noctalia)
  dconf.settings."org/gnome/desktop/interface" = {
    font-name = "Inter 10";
    document-font-name = "Inter 10";
    monospace-font-name = "FiraCode Nerd Font Mono Ret 10";
    font-antialiasing = "rgba";
    font-hinting = "slight";
    font-rgba-order = "rgb";
    cursor-theme = cursor.name;
    cursor-size = cursor.size;
  };

  # User profile avatar (Freedesktop / SDDM / Noctalia)
  home.file = {
    ".face".source = constants.assets.avatar;
    ".face.icon".source = constants.assets.avatar;
  };
}
