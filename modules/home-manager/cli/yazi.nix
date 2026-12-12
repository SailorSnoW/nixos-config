{
  pkgs,
  ...
}:
let
  rose-pine-yazi = pkgs.fetchFromGitHub {
    owner = "rose-pine";
    repo = "yazi";
    rev = "c89d745573d4fcfe0550fe6646f9f9ab1c0e51db";
    hash = "sha256-9e3dXViWl1rK9BPrGAFfs9ZL/tsG6Njz6ksuU6AIrFY=";
  };
in
{
  programs.yazi = {
    enable = true;
    enableZshIntegration = true;
    shellWrapperName = "y";

    flavors = {
      rose-pine-dawn = "${rose-pine-yazi}/flavors/rose-pine-dawn.yazi";
      rose-pine-moon = "${rose-pine-yazi}/flavors/rose-pine-moon.yazi";
    };

    theme.flavor = {
      dark = "rose-pine-moon";
      light = "rose-pine-dawn";
    };

    settings = {
      mgr.show_hidden = true;
    };
  };
}
