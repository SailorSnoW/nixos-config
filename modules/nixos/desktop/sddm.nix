{
  config,
  lib,
  outputs,
  pkgs,
  ...
}:
let
  inherit (outputs.lib.constants.theme) cursor;
  inherit (config.services.xserver) xkb;
  libinputMouse = config.services.libinput.mouse;

  # Custom Weston config for SDDM Wayland kiosk shell:
  # RTX 2060 enumerates DVI-D-1 (connector 139) before DP-1 (connector 146), causing Weston to bind
  # input and SDDM's initial login view to DVI-D-1. Disabling DVI-D-1 during greeter keeps the login
  # screen and focus on DP-1 (2560x1440); Umbriel re-enables both monitors immediately after login.
  westonIni = pkgs.writeText "weston.ini" ''
    [keyboard]
    keymap_model=${xkb.model}
    keymap_layout=${xkb.layout}
    keymap_variant=${xkb.variant}
    keymap_options=${xkb.options}

    [libinput]
    enable-tap=${lib.boolToString libinputMouse.tapping}
    left-handed=${lib.boolToString libinputMouse.leftHanded}

    [output]
    name=DP-1
    mode=preferred

    [output]
    name=DVI-D-1
    mode=off
  '';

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
  # SDDM Wayland (uses Weston compositor by default without KWin/Plasma)
  services.displayManager.sddm = {
    enable = true;
    wayland.enable = true;
    theme = "sddm-astronaut-theme";
    extraPackages = [ sddmRosePine ];
    settings = {
      Theme = {
        CursorTheme = cursor.name;
        CursorSize = cursor.size;
      };
      Wayland.CompositorCommand = "${lib.getExe pkgs.weston} --shell=kiosk -c ${westonIni}";
    };
  };

  environment.systemPackages = [ sddmRosePine ];
}
