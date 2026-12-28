{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (pkgs.stdenv.hostPlatform) isLinux;
  protonDrive = "${config.home.homeDirectory}/ProtonDrive";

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
    shellWrapperName = "y";

    flavors = {
      rose-pine-dawn = "${rose-pine-yazi}/flavors/rose-pine-dawn.yazi";
      rose-pine-moon = "${rose-pine-yazi}/flavors/rose-pine-moon.yazi";
    };

    theme.flavor = {
      dark = "rose-pine-moon";
      light = "rose-pine-dawn";
    };

    settings.mgr.show_hidden = true;

    # Browse the on-demand Proton Drive mount without downloading files: MIME types from
    # extensions, no preloading and no previews
    plugins = lib.mkIf isLinux { inherit (pkgs.yaziPlugins) mime-ext; };
    settings.plugin = lib.mkIf isLinux {
      prepend_fetchers = [
        {
          url = "${protonDrive}/**";
          run = "mime-ext.local";
          prio = "high";
          group = "mime";
        }
      ];
      prepend_preloaders = [
        {
          url = "${protonDrive}/**";
          run = "noop";
        }
      ];
      prepend_previewers = [
        {
          url = "${protonDrive}/**";
          run = "noop";
        }
      ];
    };
    keymap = lib.mkIf isLinux {
      mgr.prepend_keymap = [
        {
          on = [
            "g"
            "p"
          ];
          run = "cd ${protonDrive}";
          desc = "Proton Drive";
        }
      ];
    };
  };
}
