# Add your reusable home-manager modules to this directory, on their own file (https://nixos.wiki/wiki/Module).
# These should be stuff you would like to share with others, not your personal configurations.
{
  fastfetch = import ./fastfetch.nix;
  neovim = import ./neovim;
  yazi = import ./yazi.nix;
  zsh = import ./zsh.nix;
  btop = import ./btop.nix;

  # GUI applications
  gui = import ./gui;
  firefox = import ./firefox;

  # Desktop environments & theming (Linux)
  rose-pine = import ./rose-pine.nix;
  niri = import ./niri;
}
