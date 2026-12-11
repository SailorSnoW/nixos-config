{
  pkgs,
  ...
}:
let
  wallpaperMoon = pkgs.fetchurl {
    url = "https://raw.githubusercontent.com/rose-pine/wallpapers/5231136a4c03c027bad61f9a9d775f23feb1e5d9/illustration/leafy-moon.png";
    hash = "sha256-adxw9sKppsEs9IliLtmFpF54nrp6hr8/C0YkXxaZglU=";
  };

  sddmRosePine =
    (pkgs.sddm-astronaut.override {
      embeddedTheme = "astronaut";
      themeConfig = {
        # Display & Typography
        ScreenWidth = "2560";
        ScreenHeight = "1440";
        Font = "Montserrat";
        FontSize = "13";
        RoundCorners = "20";
        HourFormat = "HH:mm";
        DateFormat = "dddd d MMMM";

        # Background (Rosé Pine Moon leafy wallpaper)
        Background = "Backgrounds/rose-pine-moon.png";
        DimBackground = "0.15";
        CropBackground = "true";

        # Form styling
        PartialBlur = "true";
        BlurMax = "48";
        Blur = "1.5";
        HaveFormBackground = "true";
        FormPosition = "center";

        # Rosé Pine Moon palette
        HeaderTextColor = "#e0def4";
        DateTextColor = "#908caa";
        TimeTextColor = "#e0def4";

        FormBackgroundColor = "#232136";
        BackgroundColor = "#232136";
        DimBackgroundColor = "#232136";

        LoginFieldBackgroundColor = "#2a273f";
        PasswordFieldBackgroundColor = "#2a273f";
        LoginFieldTextColor = "#e0def4";
        PasswordFieldTextColor = "#e0def4";
        UserIconColor = "#c4a7e7";
        PasswordIconColor = "#c4a7e7";

        PlaceholderTextColor = "#908caa";
        WarningColor = "#eb6f92";

        LoginButtonTextColor = "#232136";
        LoginButtonBackgroundColor = "#c4a7e7";
        SystemButtonsIconsColor = "#e0def4";
        SessionButtonTextColor = "#e0def4";
        VirtualKeyboardButtonTextColor = "#e0def4";

        DropdownTextColor = "#e0def4";
        DropdownSelectedBackgroundColor = "#44415a";
        DropdownBackgroundColor = "#2a273f";

        HighlightTextColor = "#232136";
        HighlightBackgroundColor = "#ea9a97";
        HighlightBorderColor = "#c4a7e7";

        HoverUserIconColor = "#ea9a97";
        HoverPasswordIconColor = "#ea9a97";
        HoverSystemButtonsIconsColor = "#ea9a97";
        HoverSessionButtonTextColor = "#ea9a97";
        HoverVirtualKeyboardButtonTextColor = "#ea9a97";

        # Behavior
        ForceLastUser = "true";
        PasswordFocus = "true";
        HideCompletePassword = "true";
      };
    }).overrideAttrs
      (old: {
        postInstall = (old.postInstall or "") + ''
          mkdir -p $out/share/sddm/themes/sddm-astronaut-theme/Backgrounds
          chmod -R u+w $out/share/sddm/themes/sddm-astronaut-theme/Backgrounds
          cp ${wallpaperMoon} $out/share/sddm/themes/sddm-astronaut-theme/Backgrounds/rose-pine-moon.png
        '';
      });
in
{
  services.displayManager.sddm = {
    enable = true;
    wayland.enable = true;
    theme = "sddm-astronaut-theme";
    extraPackages = [ sddmRosePine ];
    settings.Theme = {
      CursorTheme = "BreezeX-RosePine-Linux";
      CursorSize = 24;
    };
  };

  services.desktopManager.plasma6.enable = true;

  programs.dconf.enable = true;
  programs.firefox.enable = true;

  # System-wide Rosé Pine SDDM theme, icons & cursors (visible to SDDM, Plasma 6, GTK, and XWayland)
  environment.systemPackages = with pkgs; [
    sddmRosePine
    rose-pine-icon-theme
    rose-pine-cursor
  ];
}
