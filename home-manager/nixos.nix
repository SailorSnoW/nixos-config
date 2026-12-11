{
  pkgs,
  ...
}:
{
  imports = [
    ./common.nix
  ];

  home.packages = with pkgs; [
    # Phase 2 user applications (uncomment when activating Phase 2):
    # discord
    # spotify
  ];

  # https://nixos.wiki/wiki/FAQ/When_do_I_update_stateVersion
  home.stateVersion = "27.05";
}
