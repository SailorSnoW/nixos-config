# Cross-system constants shared by NixOS, nix-darwin, and Home Manager modules
# (exposed as `outputs.lib.constants`).
{
  user = {
    name = "snow";
    description = "SnoW";
    email = "sailorsnow@pm.me";
    gitName = "SailorSnoW";
  };

  location = {
    address = "Paris, France";
    lat = 48.86;
    lng = 2.35;
  };

  theme = {
    cursor = {
      name = "BreezeX-RosePine-Linux";
      size = 24;
    };

    wallpapers = {
      lightRel = "Pictures/Wallpapers/anime/light/anime-pastel.png";
      darkRel = "Pictures/Wallpapers/anime/dark/anime-dark.jpg";
    };

    # Official Rosé Pine palettes (https://rosepinetheme.com/palette), used by SDDM, Firefox & Thunderbird
    palettes = {
      dawn = {
        base = "#faf4ed";
        surface = "#fffaf3";
        overlay = "#f2e9e1";
        muted = "#9893a5";
        subtle = "#797593";
        text = "#575279";
        love = "#b4637a";
        gold = "#ea9d34";
        rose = "#d7827e";
        pine = "#286983";
        foam = "#56949f";
        iris = "#907aa9";
        highlight-low = "#f4ede8";
        highlight-med = "#dfdad9";
        highlight-high = "#cecacd";
      };

      moon = {
        base = "#232136";
        surface = "#2a273f";
        overlay = "#393552";
        muted = "#6e6a86";
        subtle = "#908caa";
        text = "#e0def4";
        love = "#eb6f92";
        gold = "#f6c177";
        rose = "#ea9a97";
        pine = "#3e8fb0";
        foam = "#9ccfd8";
        iris = "#c4a7e7";
        highlight-low = "#2a283e";
        highlight-med = "#44415a";
        highlight-high = "#56526e";
      };
    };
  };

  ssh = {
    pqKex = "KexAlgorithms ^mlkem768x25519-sha256,sntrup761x25519-sha512";
  };

  assets = {
    avatar = ../assets/avatar.jpg;
    fastfetchLogo = ../assets/fastfetch/logo.jpg;
    wallpapers = {
      light = ../assets/wallpapers/anime-pastel.png;
      dark = ../assets/wallpapers/anime-dark.jpg;
    };
  };
}
