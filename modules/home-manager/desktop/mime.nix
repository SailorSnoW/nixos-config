{
  lib,
  ...
}:
{
  xdg = {
    mimeApps = {
      enable = true;

      # Prefix globs (`image/*`, `video/*`, `audio/*`) are expanded by Home Manager
      # against `shared-mime-info` at build time into exact MIME entries.
      defaultApplications = lib.concatMapAttrs (app: types: lib.genAttrs types (_: "${app}.desktop")) {
        # Images (GNOME Loupe — GTK4/Rust sandboxed via Glycin)
        "org.gnome.Loupe" = [
          "image/*"
          "image/heic"
        ];

        # Video & local audio (mpv — Wayland/Vulkan/NVDEC)
        mpv = [
          "video/*"
          "video/x-matroska"
          "video/x-msvideo"
          "audio/*"
          "audio/m4a"
          "audio/mp3"
          "audio/wav"
          "audio/x-flac"
          "audio/x-wav"
          "application/mxf"
          "application/ogg"
          "application/vnd.rn-realmedia"
          "application/vnd.rn-realmedia-vbr"
          "application/x-matroska"
          "application/x-ogg"
        ];

        # Directories (Nautilus)
        "org.gnome.Nautilus" = [
          "inode/directory"
        ];

        # Web & PDF (Firefox)
        firefox = [
          "text/html"
          "application/xhtml+xml"
          "application/pdf"
          "x-scheme-handler/http"
          "x-scheme-handler/https"
          "x-scheme-handler/about"
          "x-scheme-handler/unknown"
        ];

        # Mail (Thunderbird)
        thunderbird = [
          "x-scheme-handler/mailto"
          "message/rfc822"
        ];

        # Torrents (qBittorrent)
        "org.qbittorrent.qBittorrent" = [
          "application/x-bittorrent"
          "x-scheme-handler/magnet"
        ];
      };
    };

    # Keep declarative mimeapps.list authoritative if desktop apps try to rewrite it
    configFile."mimeapps.list".force = true;
    dataFile."applications/mimeapps.list".force = true;
  };
}
