{
  inputs,
  outputs,
  pkgs,
  lib,
  enableGui,
  isDarwin,
  config,
  ...
}:
let
  isLinux = !isDarwin;
in
{
  # You can import other home-manager modules here
  imports = [
    outputs.homeModules.zsh
    outputs.homeModules.neovim
    outputs.homeModules.fastfetch
    outputs.homeModules.yazi
    outputs.homeModules.btop
  ]
  ++ lib.optionals isLinux [
    # Textfox (Linux only)
    inputs.textfox.homeManagerModules.default
  ]
  ++ lib.optionals enableGui [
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
  ];

  home.sessionVariables = {
    EDITOR = "nvim";
  };

  home.sessionPath = [
    "$HOME/.local/bin"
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
  };
  programs.lazygit.enable = true;
  programs.ssh = {
    enable = true;
    enableDefaultConfig = false;
    settings."*" = {
      AddKeysToAgent = "yes";
    }
    // lib.optionalAttrs isDarwin {
      UseKeychain = "yes";
    };
  };

  # Nicely reload system units when changing configs (Linux only)
  systemd.user.startServices = lib.mkIf isLinux "sd-switch";

  # https://nixos.wiki/wiki/FAQ/When_do_I_update_stateVersion
  home.stateVersion = "24.11";
  # Let home Manager install and manage itself.
  programs.home-manager.enable = true;
}
