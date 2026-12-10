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
    cowsay
    kubectl
    kubernetes-helm
    k9s
    kind
    ncdu
    sops
    age
    devenv
    lazydocker
    imapsync
    uv
    mistral-vibe
    antigravity-cli
    claude-code
    pnpm
    rustup
    cargo-deny
    cargo-expand
    cargo-llvm-cov
    cargo-machete
    twiggy
    subxt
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
      UseKeychain = "yes";
    };
  };

  targets.darwin = {
    copyApps.enable = true;
    linkApps.enable = false;
  };

  # https://nixos.wiki/wiki/FAQ/When_do_I_update_stateVersion
  home.stateVersion = "24.11";
  # Let Home Manager install and manage itself.
  programs.home-manager.enable = true;
}
