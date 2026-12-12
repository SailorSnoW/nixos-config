{
  outputs,
  pkgs,
  ...
}:
{
  imports = [
    outputs.homeModules.common
  ];

  home = {
    packages = with pkgs; [
      # CLI & dev tools
      cowsay
      kubectl
      kubernetes-helm
      k9s
      kind
      devenv
      imapsync
      pnpm
      cargo-deny
      cargo-expand
      cargo-llvm-cov
      cargo-machete
      twiggy
      subxt

      # macOS GUI applications
      discord
      iina
      ice-bar
      stats
      utm
      daisydisk
      crossover
      insomnia
      transmission_4-mac
      google-chrome
      godot
    ];

    # https://nixos.wiki/wiki/FAQ/When_do_I_update_stateVersion
    stateVersion = "24.11";
  };

  targets.darwin = {
    copyApps.enable = true;
    linkApps.enable = false;
  };
}
