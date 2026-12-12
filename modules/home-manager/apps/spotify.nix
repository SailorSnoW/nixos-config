{
  config,
  inputs,
  outputs,
  pkgs,
  ...
}:
let
  spicePkgs = inputs.spicetify-nix.legacyPackages.${pkgs.stdenv.hostPlatform.system};

  spotifySandboxed = outputs.lib.mkGuiSandbox {
    inherit pkgs;
    pkg = config.programs.spicetify.spicedSpotify;
    binName = "spotify";
    rwHomePaths = [
      ".config/spotify"
      ".cache/spotify"
      ".local/share/spotify"
    ];
    dbusOwn = [
      "org.mpris.MediaPlayer2.spotify"
    ];
  };
in
{
  imports = [
    inputs.spicetify-nix.homeManagerModules.default
  ];

  programs.spicetify = {
    # Keep `enable = false` so spicetify-nix builds `spicedSpotify` without installing
    # the unsandboxed binary; we install `spotifySandboxed` below via home.packages.
    enable = false;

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

  home.packages = [ spotifySandboxed ];
}
