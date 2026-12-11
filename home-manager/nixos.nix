{
  outputs,
  pkgs,
  ...
}:
{
  imports = [
    ./common.nix
    outputs.homeModules.firefox
    outputs.homeModules.rose-pine
    outputs.homeModules.niri
  ];

  # Crisp RGB subpixel font rendering, default UI/monospace fonts & cursor for GTK3/GTK4/libadwaita
  # (keeps settings.ini writable for darkman / Noctalia)
  dconf.settings."org/gnome/desktop/interface" = {
    font-name = "Inter 10";
    document-font-name = "Inter 10";
    monospace-font-name = "FiraCode Nerd Font Mono Ret 10";
    font-antialiasing = "rgba";
    font-hinting = "slight";
    font-rgba-order = "rgb";
    cursor-theme = "BreezeX-RosePine-Linux";
    cursor-size = 24;
  };

  # User profile avatar (Freedesktop / SDDM / Noctalia)
  home.file = {
    ".face".source = ./assets/avatar.jpg;
    ".face.icon".source = ./assets/avatar.jpg;
  };

  home.packages = with pkgs; [
    # Desktop apps
    discord-phoenix
    spotify

    # CLI & AI tools
    lazydocker
    uv
    ncdu
    sops
    age
    claude-code
    antigravity-cli
    mistral-vibe
  ];

  # https://nixos.wiki/wiki/FAQ/When_do_I_update_stateVersion
  home.stateVersion = "27.05";
}
