{
  common = ./common.nix;

  # CLI & shell
  btop = ./cli/btop.nix;
  fastfetch = ./cli/fastfetch.nix;
  git = ./cli/git.nix;
  rex = ./cli/rex.nix;
  ssh = ./cli/ssh.nix;
  yazi = ./cli/yazi.nix;
  zsh = ./cli/zsh.nix;

  # Editors
  neovim = ./editors/neovim;

  # Applications
  discord = ./apps/discord.nix;
  firefox = ./apps/firefox;
  ghostty = ./apps/ghostty.nix;
  mpv = ./apps/mpv.nix;
  reverse-engineering = ./apps/reverse-engineering.nix;
  spotify = ./apps/spotify.nix;
  thunderbird = ./apps/thunderbird;

  # Linux desktop & theming
  gtk = ./desktop/gtk.nix;
  mime = ./desktop/mime.nix;
  umbriel = ./desktop/umbriel;
  rose-pine = ./desktop/rose-pine.nix;
}
