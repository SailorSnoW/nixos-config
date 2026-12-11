{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:
let
  wallpapersDir = "${config.home.homeDirectory}/Pictures/Wallpapers";
  animeDir = "${wallpapersDir}/anime";
  animeLightWallpaper = ../../../home-manager/assets/wallpapers/anime-pastel.png;
  animeDarkWallpaper = ../../../home-manager/assets/wallpapers/anime-dark.jpg;
in
{
  imports = [
    inputs.noctalia.homeModules.default
  ];

  # Declarative day (light) and night (dark) anime wallpapers
  home.file = {
    "Pictures/Wallpapers/anime/light/anime-pastel.png".source = animeLightWallpaper;
    "Pictures/Wallpapers/anime/dark/anime-dark.jpg".source = animeDarkWallpaper;
  };

  # Ensure anime wallpaper & screenshots folders exist (ready for any additional wallpapers)
  home.activation.initAnimeWallpaperDirs = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    mkdir -p "${animeDir}/dark" "${animeDir}/light" "${config.home.homeDirectory}/Pictures/Screenshots"
    rm -f "${animeDir}/dark/default-fallback.jpg" "${animeDir}/dark/default-fallback.png" "${animeDir}/light/default-fallback.png"
  '';

  programs.noctalia = {
    enable = true;
    # Started by Niri (`spawn-at-startup "noctalia"`)
    systemd.enable = false;
    checkConfig = true;

    # Ensure Noctalia hooks and template scripts always have required tools on PATH
    extraPackages = with pkgs; [
      bash
      darkman
      dconf
      gnugrep
    ];

    settings = {
      shell = {
        font_family = "Inter";
        lang = "fr";
        setup_wizard_enabled = false;
        polkit_agent = true;
        avatar_path = "~/.face";
        circular_avatar = true;
        clipboard_enabled = true;
        clipboard_keep_from_closed_apps = true;
        settings_window_translucent = true;
        # Native Niri Overview integration: start typing in Overview to search/launch apps
        niri_overview_type_to_launch_enabled = true;
        niri_overview_close_on_launch_enabled = true;

        panel = {
          transparency_mode = "glass";
          borders = true;
          shadow = true;
          wallpaper_show_names = true;
        };

        screenshot = {
          save_to_file = true;
          copy_to_clipboard = true;
          freeze_screen = true;
          annotate = true;
          directory = "~/Pictures/Screenshots";
        };

        # MRU ordering so quick Alt+Tab bounces cleanly between a game and Discord/browser
        window_switcher = {
          mru = true;
        };
      };

      # Keep notifications on secondary monitor (DVI-D-1) and strictly below fullscreen apps
      # (automatically falls back to all monitors if DVI-D-1 is disconnected)
      notification = {
        layer = "top";
        monitors = [ "DVI-D-1" ];
        follow_focused_output = false;
        max_visible = 3;
      };

      # Pin Overlay-layer OSD popups to DVI-D-1 so they never break Direct Scanout / VRR on DP-1
      osd = {
        monitors = [ "DVI-D-1" ];
        follow_focused_output = false;
        hide_delay_ms = 1200;
        kinds = {
          # Stop background lock-key polling (Caps Lock is Escape) & noisy track-change popups
          lock_keys = false;
          media = false;
        };
      };

      # Relax background telemetry polling (no bar/desktop sysmon widget; keeps Control Center System tab active)
      system.monitor = {
        enabled = true;
        cpu_poll_seconds = 5.0;
        gpu_poll_seconds = 5.0;
        memory_poll_seconds = 5.0;
        network_poll_seconds = 5.0;
        disk_poll_seconds = 30.0;
      };

      # Blurred anime wallpaper backdrop placed inside Niri's Overview background
      backdrop = {
        enabled = true;
        blur_intensity = 0.55;
        tint_intensity = 0.2;
      };

      location = {
        auto_locate = false;
        address = "Paris, France";
        latitude = 48.86;
        longitude = 2.35;
      };

      weather = {
        enabled = true;
        unit = "celsius";
      };

      theme = {
        # Initial baseline; live day/night switching is driven by darkman (`noctalia msg theme-mode-set`)
        mode = "dark";
        shell_mode = "follow";
        source = "wallpaper";
        wallpaper_scheme = "m3-content";
        # Let darkman remain the single owner of /org/gnome/desktop/interface/color-scheme
        sync_color_scheme = false;

        templates = {
          enable_builtin_templates = true;
          # Option A: Noctalia + Niri focus-ring/tabs + GTK3/GTK4 follow anime wallpaper Material 3;
          # Ghostty / Neovim / btop stay on Rosé Pine (coherent with macOS).
          builtin_ids = [
            "niri"
            "gtk3"
            "gtk4"
          ];
        };
      };

      wallpaper = {
        enabled = true;
        fill_mode = "crop";
        transition = [
          "fade"
          "disc"
        ];
        transition_duration = 900;
        transition_on_startup = true;
        directory = "~/Pictures/Wallpapers/anime";
        directory_dark = "~/Pictures/Wallpapers/anime/dark";
        directory_light = "~/Pictures/Wallpapers/anime/light";
        default.path = "~/Pictures/Wallpapers/anime/dark/anime-dark.jpg";
      };

      bar.default = {
        enabled = true;
        layer = "top";
        position = "top";
        thickness = 34;
        background_opacity = 0.68;
        compositor_blur = true;
        border_width = 1.0;
        radius = 14;
        concave_edge_corners = false;
        margin_ends = 12;
        margin_edge = 8;
        padding = 12;
        widget_spacing = 8;
        shadow = true;
        start = [
          "launcher"
          "workspaces"
          "active_window"
        ];
        center = [
          "clock"
          "media"
        ];
        end = [
          "tray"
          "clipboard"
          "wallpaper"
          "notifications"
          "volume"
          "bluetooth"
          "network"
          "control-center"
          "session"
        ];
      };

      # Frosted-glass auto-hide dock enabled on BOTH DP-1 and DVI-D-1
      dock = {
        enabled = true;
        layer = "top";
        position = "bottom";
        active_monitor_only = false;
        auto_hide = true;
        smart_auto_hide = true;
        auto_hide_reveal_delay_ms = 350;
        reserve_space = false;
        background_opacity = 0.65;
        compositor_blur = true;
        border_width = 1.0;
        radius = 16;
        concave_edge_corners = false;
        margin_edge = 8;
        icon_size = 38;
        magnification = true;
        magnification_scale = 1.35;
        show_running = true;
        show_dots = true;
        pinned = [
          "firefox"
          "com.mitchellh.ghostty"
          "org.gnome.Nautilus"
          "discord"
          "spotify"
          "steam"
        ];
      };

      lockscreen = {
        enabled = true;
        lock_before_suspend = true;
        blurred_desktop = true;
        transition = [
          "fade"
          "zoom"
        ];
        transition_duration = 800;
        blur_intensity = 0.6;
        tint_intensity = 0.25;
      };

      idle = {
        behavior_order = [
          "lock"
          "screen_off"
        ];
        behavior = {
          lock = {
            enabled = true;
            timeout = 600.0;
            action = "lock";
          };
          screen_off = {
            enabled = true;
            timeout = 900.0;
            locked_timeout = 60.0;
            action = "screen_off";
          };
        };
      };

      hooks = {
        # Sync Noctalia theme mode and matching anime wallpaper with darkman right after startup
        started = [
          ''sh -c 'mode=$(darkman get 2>/dev/null) || exit 0; noctalia msg theme-mode-set "$mode"; if [ "$mode" = "light" ]; then noctalia msg wallpaper-set "$HOME/Pictures/Wallpapers/anime/light/anime-pastel.png"; else noctalia msg wallpaper-set "$HOME/Pictures/Wallpapers/anime/dark/anime-dark.jpg"; fi' ''
        ];
      };
    };
  };
}
