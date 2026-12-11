{
  outputs,
  pkgs,
  ...
}:
{
  imports = [
    ./common.nix
    outputs.homeModules.rose-pine
  ];

  home.packages = with pkgs; [
    # Desktop apps
    discord-phoenix
    spotify

    # CLI & AI tools
    lazydocker
    uv
    ncdu
    sops
    age
    claude-code
    antigravity-cli
    mistral-vibe
  ];

  # https://nixos.wiki/wiki/FAQ/When_do_I_update_stateVersion
  home.stateVersion = "27.05";
}
