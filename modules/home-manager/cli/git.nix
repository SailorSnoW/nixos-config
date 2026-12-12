{
  lib,
  outputs,
  ...
}:
let
  inherit (outputs.lib.constants) user;
in
{
  programs = {
    git = {
      enable = true;
      signing.format = lib.mkDefault null;
      settings.user = {
        name = user.gitName;
        inherit (user) email;
      };
    };

    lazygit.enable = true;

    gh = {
      enable = true;
      settings.git_protocol = "ssh";
    };
  };
}
