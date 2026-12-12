{
  config,
  outputs,
  ...
}:
{
  nix = {
    settings = {
      experimental-features = [
        "nix-command"
        "flakes"
      ];
      trusted-users = [ "root" ];
      allowed-users = [
        "root"
        config.custom.user.name
      ];
      http-connections = 50;
      warn-dirty = false;
      accept-flake-config = false;
    };

    optimise.automatic = true;

    gc = {
      automatic = true;
      options = "--delete-older-than 30d";
    };
  };

  nixpkgs = {
    config.allowUnfree = true;
    overlays = [ outputs.overlays.default ];
  };
}
