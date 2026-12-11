{
  pkgs,
  ...
}:
{
  imports = [
    ./common.nix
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
    cargo-deny
    cargo-expand
    cargo-llvm-cov
    cargo-machete
    twiggy
    subxt
  ];

  programs.ssh.settings."*".UseKeychain = "yes";

  targets.darwin = {
    copyApps.enable = true;
    linkApps.enable = false;
  };

  # https://nixos.wiki/wiki/FAQ/When_do_I_update_stateVersion
  home.stateVersion = "24.11";
}
