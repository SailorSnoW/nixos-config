{
  pkgs,
  ...
}:
{
  programs.mpv = {
    enable = true;

    scripts = with pkgs.mpvScripts; [
      uosc
      thumbfast
      mpris
    ];

    defaultProfiles = [ "high-quality" ];

    config = {
      # --- Wayland + Vulkan + RTX 2060 (Turing TU106) ---
      vo = "gpu-next";
      gpu-api = "vulkan";
      gpu-context = "waylandvk";
      # Prefer native NVDEC -> Vulkan Video -> NVDEC copy (avoids nvidia-vaapi-driver quirks
      # and falls back cleanly to CPU for AV1, which Turing lacks hardware decode for).
      hwdec = "nvdec,vulkan,nvdec-copy";
      # Smooth frame pacing for 24/30/60 fps playback on 165 Hz DP-1
      video-sync = "display-resample";
      interpolation = true;
      tscale = "oversample";

      # --- PipeWire audio (matches 48 kHz low-latency Focusrite Scarlett setup) ---
      ao = "pipewire";
      volume = 100;
      volume-max = 150;
      audio-file-auto = "fuzzy";
      audio-display = "embedded-first";

      # --- Frameless UI for uosc + Umbriel `prefer_no_csd` ---
      osc = false;
      osd-bar = false;
      border = false;
      osd-font = "Inter";
      sub-font = "Inter";
      sub-auto = "fuzzy";

      # --- Everyday playback ergonomics ---
      keep-open = true;
      save-position-on-quit = true;
      watch-later-options = "start,vid,aid,sid";
      screenshot-format = "png";
      screenshot-directory = "~/Pictures/Screenshots";

      # --- Streaming via bundled yt-dlp (skip AV1 on Turing RTX 2060; cap to 1440p) ---
      ytdl-format = "bestvideo[height<=?1440][vcodec!^=av01]+bestaudio/best[height<=?1440]";
    };

    scriptOpts = {
      uosc = {
        languages = "fr,en";
        top_bar = "no-border";
        refine = "text_width";
      };
      thumbfast = {
        # Keep thumbnail generation on CPU to avoid extra NVDEC sessions / VRAM spikes on 6 Go RTX 2060
        hwdec = false;
        max_width = 240;
        max_height = 240;
      };
    };

    bindings = {
      SPACE = "cycle pause; script-binding uosc/flash-pause-indicator";
      MBTN_RIGHT = "script-binding uosc/menu";
      MENU = "script-binding uosc/menu";
      TAB = "script-binding uosc/toggle-ui";
      RIGHT = "seek 5; script-binding uosc/flash-timeline";
      LEFT = "seek -5; script-binding uosc/flash-timeline";
      UP = "add volume 5; script-binding uosc/flash-volume";
      DOWN = "add volume -5; script-binding uosc/flash-volume";
      WHEEL_UP = "add volume 5; script-binding uosc/flash-volume";
      WHEEL_DOWN = "add volume -5; script-binding uosc/flash-volume";
      m = "no-osd cycle mute; script-binding uosc/flash-volume";
    };
  };

  # Expose ffmpeg & ffprobe in CLI (already in mpv's closure)
  home.packages = [ pkgs.ffmpeg ];
}
