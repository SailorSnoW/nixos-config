{
  lib,
  pkgs,
  ...
}:
let
  inherit (pkgs.stdenv.hostPlatform) isDarwin isLinux;
in
{
  programs.ghostty = {
    enable = true;
    package = if isDarwin then pkgs.ghostty-bin else pkgs.ghostty;
    enableZshIntegration = true;

    settings = {
      theme = "light:Rose Pine Dawn,dark:Rose Pine Moon";
      window-theme = "system";
      background-opacity = 0.8;
      background-blur = true;

      window-padding-x = 10;
      window-padding-y = 10;

      click-repeat-interval = 0;
      confirm-close-surface = false;
      focus-follows-mouse = true;
    }
    // lib.optionalAttrs isLinux {
      font-size = 12;
      font-family = "FiraCode Nerd Font Mono";
      window-height = 23;
      window-width = 80;
      window-vsync = false;
      window-decoration = "none";
    }
    // lib.optionalAttrs isDarwin {
      # macOS specific - larger for Retina display
      font-size = 15;
      font-thicken = true;
      font-family = "FiraCode Nerd Font Mono Ret";
      window-height = 30;
      window-width = 100;
      window-vsync = true;
      macos-titlebar-style = "transparent";
      macos-option-as-alt = true;

      # Keybindings
      keybind = [
        # Splits
        "super+d=new_split:right"
        "super+shift+d=new_split:down"
        # Navigation entre splits (vim-style)
        "super+h=goto_split:left"
        "super+l=goto_split:right"
        "super+j=goto_split:bottom"
        "super+k=goto_split:top"
        # Resize splits (Cmd+Ctrl + vim keys)
        "super+ctrl+h=resize_split:left,50"
        "super+ctrl+l=resize_split:right,50"
        "super+ctrl+k=resize_split:up,50"
        "super+ctrl+j=resize_split:down,50"
        # Maximize/zoom
        "super+alt+m=toggle_fullscreen"
        "super+shift+enter=toggle_split_zoom"
      ];
    };
  };
}
