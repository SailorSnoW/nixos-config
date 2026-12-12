{
  # Homebrew (for casks and App Store apps not available in nixpkgs)
  homebrew = {
    enable = true;
    onActivation = {
      autoUpdate = false;
      upgrade = false;
      cleanup = "zap";
    };
    global = {
      brewfile = true;
    };
    taps = [
      "r0gue-io/pop-cli"
      "gcenx/wine"
      "Sikarugir-App/sikarugir"
    ];
    brews = [
      "r0gue-io/pop-cli/pop"
    ];
    casks = [
      "anydesk"
      "claude"
      "cleanshot"
      "docker-desktop"
      "helium-browser"
      "minecraft"
      "notion"
      "nvidia-geforce-now"
      "obs"
      "playonmac"
      "proton-drive"
      "protonvpn"
      "puremac"
      "safari-technology-preview"
      "soulseek"
      "spotify"
      "steam"
      "stremio"
      "tailscale-app"
      "vivaldi"
      "gcenx/wine/wine-stable"
      "Sikarugir-App/sikarugir/sikarugir"
    ];
    masApps = {
      Bitwarden = 1352778147;
      "CANAL+" = 694580816;
      CrystalFetch = 6454431289;
      "Disk Inspector" = 446243721;
      FastScrobbler = 6759501541;
      "Logic Pro" = 1615087040;
      "The Unarchiver" = 425424353;
      Vimari = 1480933944;
      "Windows App" = 1295203466;
      Xcode = 497799835;
    };
  };
}
