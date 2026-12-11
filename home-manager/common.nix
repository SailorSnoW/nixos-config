{
  outputs,
  pkgs,
  ...
}:
{
  imports = [
    outputs.homeModules.zsh
    outputs.homeModules.neovim
    outputs.homeModules.fastfetch
    outputs.homeModules.yazi
    outputs.homeModules.btop
    outputs.homeModules.gui
  ];

  home.packages = with pkgs; [
    rustup
  ];

  home.sessionVariables = {
    EDITOR = "nvim";
  };

  home.sessionPath = [
    "$HOME/.local/bin"
    "$HOME/.cargo/bin"
  ];

  programs.direnv = {
    enable = true;
    enableZshIntegration = true;
    nix-direnv.enable = true;
  };
  programs.git = {
    enable = true;
    signing.format = null;
    settings.user = {
      name = "SailorSnoW";
      email = "sailorsnow@pm.me";
    };
  };
  programs.eza = {
    enable = true;
    enableZshIntegration = true;
  };
  programs.zoxide = {
    enable = true;
    enableZshIntegration = true;
    options = [ "--cmd cd" ];
  };
  programs.lazygit.enable = true;
  programs.gh.enable = true;
  programs.ssh = {
    enable = true;
    enableDefaultConfig = false;
    settings."*" = {
      AddKeysToAgent = "yes";
    };
  };

  # Let Home Manager install and manage itself.
  programs.home-manager.enable = true;
}
