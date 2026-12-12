{
  inputs,
  pkgs,
  ...
}:
let
  spicePkgs = inputs.spicetify-nix.legacyPackages.${pkgs.stdenv.hostPlatform.system};
in
{
  imports = [
    inputs.spicetify-nix.homeManagerModules.default
  ];

  programs.spicetify = {
    enable = true;

    # Comfy theme with built-in Rosé Pine Moon palette (matches Ghostty, Neovim & btop)
    theme = spicePkgs.themes.comfy;
    colorScheme = "rose-pine-moon";

    enabledExtensions = with spicePkgs.extensions; [
      hidePodcasts # Remove podcasts & audiobooks clutter from Home and sidebar
      shuffle # True unbiased Fisher-Yates shuffle (shuffle+)
      keyboardShortcut # Vim-style & quick keyboard shortcuts inside Spotify
      playNext # Add "Play Next" to track context menus
    ];

    enabledCustomApps = with spicePkgs.apps; [
      lyricsPlus # Synchronized lyrics view with clean Comfy theme integration
    ];
  };
}
