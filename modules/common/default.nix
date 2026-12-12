{
  lib,
  outputs,
  pkgs,
  ...
}:
let
  inherit (outputs.lib) constants;
in
{
  imports = [
    ./nix.nix
    ./fonts.nix
  ];

  options.custom.user = {
    name = lib.mkOption {
      type = lib.types.str;
      default = constants.user.name;
      description = "Primary user account name.";
    };

    description = lib.mkOption {
      type = lib.types.str;
      default = constants.user.description;
      description = "Human-readable display name for the primary user.";
    };
  };

  config = {
    programs.zsh.enable = true;

    environment.systemPackages = with pkgs; [
      git
      curl
      wget
      ripgrep
      jq
    ];
  };
}
