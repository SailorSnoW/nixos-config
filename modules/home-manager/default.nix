{
  common = ./common.nix;

  # CLI & shell
  btop = ./cli/btop.nix;
  fastfetch = ./cli/fastfetch.nix;
  git = ./cli/git.nix;
  ssh = ./cli/ssh.nix;
  yazi = ./cli/yazi.nix;
  zsh = ./cli/zsh.nix;

  # Editors
  neovim = ./editors/neovim;

  # Applications
  firefox = ./apps/firefox;
  ghostty = ./apps/ghostty.nix;
  reverse-engineering = ./apps/reverse-engineering.nix;
  spotify = ./apps/spotify.nix;
  thunderbird = ./apps/thunderbird;

  # Linux desktop & theming
  gtk = ./desktop/gtk.nix;
  niri = ./desktop/niri;
  rose-pine = ./desktop/rose-pine.nix;
}
