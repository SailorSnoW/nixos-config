{
  programs.fastfetch = {
    enable = true;
  };

  xdg.configFile."fastfetch".source = ../../dotfiles/fastfetch;

  home.file."Pictures/fastfetch_logos" = {
    source = ../../home-manager/assets/fastfetch;
    recursive = true;
  };
}
