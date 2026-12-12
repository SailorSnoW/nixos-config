{
  lib,
  pkgs,
  ...
}:
let
  rose-pine-btop = pkgs.fetchFromGitHub {
    owner = "rose-pine";
    repo = "btop";
    rev = "c27e5d48e44e8bd115a2838ecf8cf1f3ea39475e";
    hash = "sha256-vtqqMEQbPOSRfQ28RIln5zZ4cZlyB3sMc2NaLUcITWo=";
  };
in
{
  programs.btop = {
    enable = true;
    settings = {
      theme_background = false;
      vim_keys = true;
    }
    // lib.optionalAttrs pkgs.stdenv.hostPlatform.isLinux {
      # Symlink atomically updated by darkman (rose-pine-dawn <-> rose-pine-moon)
      color_theme = "rose-pine-active";
    };
  };

  xdg.configFile = lib.mkIf pkgs.stdenv.hostPlatform.isLinux {
    "btop/themes/rose-pine-dawn.theme".source = "${rose-pine-btop}/rose-pine-dawn.theme";
    "btop/themes/rose-pine-moon.theme".source = "${rose-pine-btop}/rose-pine-moon.theme";
  };
}
