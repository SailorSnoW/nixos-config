{
  config,
  lib,
  pkgs,
  ...
}:
let
  rose-pine-discord = pkgs.fetchFromGitHub {
    owner = "rose-pine";
    repo = "discord";
    rev = "e31f74b5a4e9c56a3e4762350f89d20881f76013";
    hash = "sha256-pwiFCJClOl5IvnbnT/bZtshK3nEAq7bdXtEdnHcTFIk=";
  };

  wallpaperDawn = pkgs.fetchurl {
    url = "https://raw.githubusercontent.com/rose-pine/wallpapers/5231136a4c03c027bad61f9a9d775f23feb1e5d9/illustration/leafy-dawn.png";
    hash = "sha256-yk0epLXCV5wwxbiRG9gpmuB/jUM4vr+wukkRMACcuXI=";
  };

  wallpaperMoon = pkgs.fetchurl {
    url = "https://raw.githubusercontent.com/rose-pine/wallpapers/5231136a4c03c027bad61f9a9d775f23feb1e5d9/illustration/leafy-moon.png";
    hash = "sha256-adxw9sKppsEs9IliLtmFpF54nrp6hr8/C0YkXxaZglU=";
  };

  # Official Rosé Pine Moon (dark) Plasma 6 color scheme
  # Palette: Base #232136, Surface #2a273f, Overlay #393552, Text #e0def4,
  # Subtle #908caa, Muted #6e6a86, Love #eb6f92, Gold #f6c177, Rose #ea9a97,
  # Pine #3e8fb0, Foam #9ccfd8, Iris #c4a7e7, Highlight Med #44415a
  rosePineMoonColors = ''
    [ColorEffects:Disabled]
    Color=57,53,82
    ColorAmount=0
    ColorEffect=0
    ContrastAmount=0.65
    ContrastEffect=1
    IntensityAmount=0.1
    IntensityEffect=2

    [ColorEffects:Inactive]
    ChangeSelectionColor=true
    Color=68,65,90
    ColorAmount=0.025
    ColorEffect=2
    ContrastAmount=0.1
    ContrastEffect=2
    Enable=false
    IntensityAmount=0
    IntensityEffect=0

    [Colors:Button]
    BackgroundAlternate=68,65,90
    BackgroundNormal=57,53,82
    DecorationFocus=196,167,231
    DecorationHover=234,154,151
    ForegroundActive=196,167,231
    ForegroundInactive=144,140,170
    ForegroundLink=156,207,216
    ForegroundNegative=235,111,146
    ForegroundNeutral=246,193,119
    ForegroundNormal=224,222,244
    ForegroundPositive=62,143,176
    ForegroundVisited=196,167,231

    [Colors:Complementary]
    BackgroundAlternate=57,53,82
    BackgroundNormal=42,39,63
    DecorationFocus=196,167,231
    DecorationHover=234,154,151
    ForegroundActive=196,167,231
    ForegroundInactive=144,140,170
    ForegroundLink=156,207,216
    ForegroundNegative=235,111,146
    ForegroundNeutral=246,193,119
    ForegroundNormal=224,222,244
    ForegroundPositive=62,143,176
    ForegroundVisited=196,167,231

    [Colors:Header]
    BackgroundAlternate=35,33,54
    BackgroundNormal=42,39,63
    DecorationFocus=196,167,231
    DecorationHover=234,154,151
    ForegroundActive=196,167,231
    ForegroundInactive=144,140,170
    ForegroundLink=156,207,216
    ForegroundNegative=235,111,146
    ForegroundNeutral=246,193,119
    ForegroundNormal=224,222,244
    ForegroundPositive=62,143,176
    ForegroundVisited=196,167,231

    [Colors:Header][Inactive]
    BackgroundAlternate=42,39,63
    BackgroundNormal=35,33,54
    DecorationFocus=196,167,231
    DecorationHover=234,154,151
    ForegroundActive=196,167,231
    ForegroundInactive=110,106,134
    ForegroundLink=156,207,216
    ForegroundNegative=235,111,146
    ForegroundNeutral=246,193,119
    ForegroundNormal=144,140,170
    ForegroundPositive=62,143,176
    ForegroundVisited=196,167,231

    [Colors:Selection]
    BackgroundAlternate=86,82,110
    BackgroundNormal=196,167,231
    DecorationFocus=196,167,231
    DecorationHover=234,154,151
    ForegroundActive=35,33,54
    ForegroundInactive=57,53,82
    ForegroundLink=35,33,54
    ForegroundNegative=235,111,146
    ForegroundNeutral=246,193,119
    ForegroundNormal=35,33,54
    ForegroundPositive=62,143,176
    ForegroundVisited=57,53,82

    [Colors:Tooltip]
    BackgroundAlternate=42,39,63
    BackgroundNormal=57,53,82
    DecorationFocus=196,167,231
    DecorationHover=234,154,151
    ForegroundActive=196,167,231
    ForegroundInactive=144,140,170
    ForegroundLink=156,207,216
    ForegroundNegative=235,111,146
    ForegroundNeutral=246,193,119
    ForegroundNormal=224,222,244
    ForegroundPositive=62,143,176
    ForegroundVisited=196,167,231

    [Colors:View]
    BackgroundAlternate=42,39,63
    BackgroundNormal=35,33,54
    DecorationFocus=196,167,231
    DecorationHover=234,154,151
    ForegroundActive=196,167,231
    ForegroundInactive=144,140,170
    ForegroundLink=156,207,216
    ForegroundNegative=235,111,146
    ForegroundNeutral=246,193,119
    ForegroundNormal=224,222,244
    ForegroundPositive=62,143,176
    ForegroundVisited=196,167,231

    [Colors:Window]
    BackgroundAlternate=57,53,82
    BackgroundNormal=42,39,63
    DecorationFocus=196,167,231
    DecorationHover=234,154,151
    ForegroundActive=196,167,231
    ForegroundInactive=144,140,170
    ForegroundLink=156,207,216
    ForegroundNegative=235,111,146
    ForegroundNeutral=246,193,119
    ForegroundNormal=224,222,244
    ForegroundPositive=62,143,176
    ForegroundVisited=196,167,231

    [General]
    ColorScheme=RosePineMoon
    Name=Rosé Pine Moon
    shadeSortColumn=true

    [KDE]
    contrast=4

    [WM]
    activeBackground=42,39,63
    activeBlend=224,222,244
    activeForeground=224,222,244
    inactiveBackground=35,33,54
    inactiveBlend=144,140,170
    inactiveForeground=144,140,170
  '';

  # Official Rosé Pine Dawn (light) Plasma 6 color scheme
  # Palette: Base #faf4ed, Surface #fffaf3, Overlay #f2e9e1, Text #575279,
  # Subtle #797593, Muted #9893a5, Love #b4637a, Gold #ea9d34, Rose #d7827e,
  # Pine #286983, Foam #56949f, Iris #907aa9, Highlight Med #dfdad9
  rosePineDawnColors = ''
    [ColorEffects:Disabled]
    Color=242,233,225
    ColorAmount=0
    ColorEffect=0
    ContrastAmount=0.65
    ContrastEffect=1
    IntensityAmount=0.1
    IntensityEffect=2

    [ColorEffects:Inactive]
    ChangeSelectionColor=true
    Color=223,218,217
    ColorAmount=0.025
    ColorEffect=2
    ContrastAmount=0.1
    ContrastEffect=2
    Enable=false
    IntensityAmount=0
    IntensityEffect=0

    [Colors:Button]
    BackgroundAlternate=223,218,217
    BackgroundNormal=242,233,225
    DecorationFocus=144,122,169
    DecorationHover=215,130,126
    ForegroundActive=144,122,169
    ForegroundInactive=121,117,147
    ForegroundLink=40,105,131
    ForegroundNegative=180,99,122
    ForegroundNeutral=234,157,52
    ForegroundNormal=87,82,121
    ForegroundPositive=86,148,159
    ForegroundVisited=144,122,169

    [Colors:Complementary]
    BackgroundAlternate=242,233,225
    BackgroundNormal=250,244,237
    DecorationFocus=144,122,169
    DecorationHover=215,130,126
    ForegroundActive=144,122,169
    ForegroundInactive=121,117,147
    ForegroundLink=40,105,131
    ForegroundNegative=180,99,122
    ForegroundNeutral=234,157,52
    ForegroundNormal=87,82,121
    ForegroundPositive=86,148,159
    ForegroundVisited=144,122,169

    [Colors:Header]
    BackgroundAlternate=242,233,225
    BackgroundNormal=250,244,237
    DecorationFocus=144,122,169
    DecorationHover=215,130,126
    ForegroundActive=144,122,169
    ForegroundInactive=121,117,147
    ForegroundLink=40,105,131
    ForegroundNegative=180,99,122
    ForegroundNeutral=234,157,52
    ForegroundNormal=87,82,121
    ForegroundPositive=86,148,159
    ForegroundVisited=144,122,169

    [Colors:Header][Inactive]
    BackgroundAlternate=250,244,237
    BackgroundNormal=242,233,225
    DecorationFocus=144,122,169
    DecorationHover=215,130,126
    ForegroundActive=144,122,169
    ForegroundInactive=152,147,165
    ForegroundLink=40,105,131
    ForegroundNegative=180,99,122
    ForegroundNeutral=234,157,52
    ForegroundNormal=121,117,147
    ForegroundPositive=86,148,159
    ForegroundVisited=144,122,169

    [Colors:Selection]
    BackgroundAlternate=215,130,126
    BackgroundNormal=144,122,169
    DecorationFocus=144,122,169
    DecorationHover=215,130,126
    ForegroundActive=255,250,243
    ForegroundInactive=242,233,225
    ForegroundLink=255,250,243
    ForegroundNegative=180,99,122
    ForegroundNeutral=234,157,52
    ForegroundNormal=255,250,243
    ForegroundPositive=86,148,159
    ForegroundVisited=242,233,225

    [Colors:Tooltip]
    BackgroundAlternate=242,233,225
    BackgroundNormal=255,250,243
    DecorationFocus=144,122,169
    DecorationHover=215,130,126
    ForegroundActive=144,122,169
    ForegroundInactive=121,117,147
    ForegroundLink=40,105,131
    ForegroundNegative=180,99,122
    ForegroundNeutral=234,157,52
    ForegroundNormal=87,82,121
    ForegroundPositive=86,148,159
    ForegroundVisited=144,122,169

    [Colors:View]
    BackgroundAlternate=244,237,232
    BackgroundNormal=255,250,243
    DecorationFocus=144,122,169
    DecorationHover=215,130,126
    ForegroundActive=144,122,169
    ForegroundInactive=121,117,147
    ForegroundLink=40,105,131
    ForegroundNegative=180,99,122
    ForegroundNeutral=234,157,52
    ForegroundNormal=87,82,121
    ForegroundPositive=86,148,159
    ForegroundVisited=144,122,169

    [Colors:Window]
    BackgroundAlternate=242,233,225
    BackgroundNormal=250,244,237
    DecorationFocus=144,122,169
    DecorationHover=215,130,126
    ForegroundActive=144,122,169
    ForegroundInactive=121,117,147
    ForegroundLink=40,105,131
    ForegroundNegative=180,99,122
    ForegroundNeutral=234,157,52
    ForegroundNormal=87,82,121
    ForegroundPositive=86,148,159
    ForegroundVisited=144,122,169

    [General]
    ColorScheme=RosePineDawn
    Name=Rosé Pine Dawn
    shadeSortColumn=true

    [KDE]
    contrast=4

    [WM]
    activeBackground=250,244,237
    activeBlend=87,82,121
    activeForeground=87,82,121
    inactiveBackground=242,233,225
    inactiveBlend=121,117,147
    inactiveForeground=121,117,147
  '';
in
{
  # Install Plasma 6 Rosé Pine color schemes (Dawn & Moon)
  xdg.dataFile = {
    "color-schemes/RosePineDawn.colors".text = rosePineDawnColors;
    "color-schemes/RosePineMoon.colors".text = rosePineMoonColors;
  };

  # Rosé Pine Dawn & Moon wallpapers
  home.file = {
    "Pictures/Wallpapers/rose-pine-dawn.png".source = wallpaperDawn;
    "Pictures/Wallpapers/rose-pine-moon.png".source = wallpaperMoon;
  };

  # Official Rosé Pine Discord CSS variants (symlinked live by darkman into vesktop/themes)
  xdg.configFile = {
    "vesktop/rose-pine-variants/rose-pine-dawn.css".source =
      "${rose-pine-discord}/dist/rose-pine-dawn.css";
    "vesktop/rose-pine-variants/rose-pine-moon.css".source =
      "${rose-pine-discord}/dist/rose-pine-moon.css";
  };

  # Seed active symlinks for btop and Vesktop so they always exist on first launch
  home.activation.initRosePineActiveThemes = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    mkdir -p "${config.xdg.configHome}/btop/themes" "${config.xdg.configHome}/vesktop/themes"
    if [ ! -e "${config.xdg.configHome}/btop/themes/rose-pine-active.theme" ]; then
      ln -sfn "${config.xdg.configHome}/btop/themes/rose-pine-moon.theme" \
        "${config.xdg.configHome}/btop/themes/rose-pine-active.theme"
    fi
    if [ ! -e "${config.xdg.configHome}/vesktop/themes/rose-pine.theme.css" ]; then
      ln -sfn "${config.xdg.configHome}/vesktop/rose-pine-variants/rose-pine-moon.css" \
        "${config.xdg.configHome}/vesktop/themes/rose-pine.theme.css"
    fi
  '';

  # Automatic day/night switching at real astronomical sunrise & sunset (Paris)
  services.darkman = {
    enable = true;
    settings = {
      lat = 48.86;
      lng = 2.35;
      usegeoclue = false;
      dbusserver = true;
      # Let xdg-desktop-portal-kde own the XDG Settings portal (avoids conflicts in Plasma 6)
      portal = false;
    };

    scripts = {
      rose-pine = ''
        mode="$1"
        if [ "$mode" = "light" ]; then
          color_scheme="RosePineDawn"
          icon_theme="rose-pine-dawn"
          cursor_theme="BreezeX-RosePineDawn-Linux"
          wallpaper="$HOME/Pictures/Wallpapers/rose-pine-dawn.png"
          btop_theme="${config.xdg.configHome}/btop/themes/rose-pine-dawn.theme"
          vesktop_css="${config.xdg.configHome}/vesktop/rose-pine-variants/rose-pine-dawn.css"
          portal_scheme="prefer-light"
        else
          color_scheme="RosePineMoon"
          icon_theme="rose-pine-moon"
          cursor_theme="BreezeX-RosePine-Linux"
          wallpaper="$HOME/Pictures/Wallpapers/rose-pine-moon.png"
          btop_theme="${config.xdg.configHome}/btop/themes/rose-pine-moon.theme"
          vesktop_css="${config.xdg.configHome}/vesktop/rose-pine-variants/rose-pine-moon.css"
          portal_scheme="prefer-dark"
        fi

        # 1. btop & Vesktop active theme symlinks (always work, even headless/SSH)
        mkdir -p "${config.xdg.configHome}/btop/themes" "${config.xdg.configHome}/vesktop/themes"
        ln -sfn "$btop_theme" "${config.xdg.configHome}/btop/themes/rose-pine-active.theme"
        ln -sfn "$vesktop_css" "${config.xdg.configHome}/vesktop/themes/rose-pine.theme.css"
        ${pkgs.procps}/bin/pkill -USR2 btop 2>/dev/null || true

        # 2. GTK4 / libadwaita / dconf preference
        ${pkgs.dconf}/bin/dconf write /org/gnome/desktop/interface/color-scheme "'$portal_scheme'" 2>/dev/null || true

        # 3. KDE Plasma 6 (colors -> also syncs Breeze GTK3/GTK4 + xdg-desktop-portal-kde -> Ghostty/Neovim/Firefox)
        # Keep Plasma style on `default` (Breeze Adaptive) so panel/widgets follow Rosé Pine colors.
        ${pkgs.kdePackages.plasma-workspace}/bin/plasma-apply-desktoptheme default 2>/dev/null || true
        ${pkgs.kdePackages.plasma-workspace}/bin/plasma-apply-colorscheme "$color_scheme" 2>/dev/null || true
        ${pkgs.kdePackages.plasma-workspace}/bin/plasma-apply-cursortheme "$cursor_theme" 2>/dev/null || true
        ${pkgs.kdePackages.plasma-workspace}/bin/plasma-apply-wallpaperimage "$wallpaper" 2>/dev/null || true

        if [ -x "${pkgs.kdePackages.plasma-workspace}/libexec/plasma-changeicons" ]; then
          "${pkgs.kdePackages.plasma-workspace}/libexec/plasma-changeicons" "$icon_theme" 2>/dev/null || true
        else
          ${pkgs.kdePackages.kconfig}/bin/kwriteconfig6 --file kdeglobals --group Icons --key Theme "$icon_theme" 2>/dev/null || true
        fi
      '';
    };
  };

  # Wait until Plasma Shell is up before darkman runs its initial switch on login
  systemd.user.services.darkman.Unit.After = [ "plasma-plasmashell.service" ];
}
