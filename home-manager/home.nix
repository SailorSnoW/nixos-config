{
  inputs,
  outputs,
  pkgs,
  lib,
  enableGui,
  isDarwin,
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

  home.packages =
    with pkgs;
    [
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
    ]
    ++ lib.optionals isDarwin [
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
  ]
  ++ lib.optionals isDarwin [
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

  targets.darwin = lib.mkIf isDarwin {
    copyApps.enable = true;
    linkApps.enable = false;
  };

  # https://nixos.wiki/wiki/FAQ/When_do_I_update_stateVersion
  home.stateVersion = "24.11";
  # Let home Manager install and manage itself.
  programs.home-manager.enable = true;
}
