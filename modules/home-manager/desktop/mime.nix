{
  xdg = {
    mimeApps = {
      enable = true;

      # Prefix globs (`image/*`, `video/*`, `audio/*`) are expanded by Home Manager
      # against `shared-mime-info` at build time into exact MIME entries.
      defaultApplications = {
        # Images (GNOME Loupe — GTK4/Rust sandboxed via Glycin)
        "image/*" = "org.gnome.Loupe.desktop";
        "image/heic" = "org.gnome.Loupe.desktop";

        # Video & local audio (mpv — Wayland/Vulkan/NVDEC)
        "video/*" = "mpv.desktop";
        "video/x-matroska" = "mpv.desktop";
        "video/x-msvideo" = "mpv.desktop";
        "audio/*" = "mpv.desktop";
        "audio/m4a" = "mpv.desktop";
        "audio/mp3" = "mpv.desktop";
        "audio/wav" = "mpv.desktop";
        "audio/x-flac" = "mpv.desktop";
        "audio/x-wav" = "mpv.desktop";
        "application/mxf" = "mpv.desktop";
        "application/ogg" = "mpv.desktop";
        "application/vnd.rn-realmedia" = "mpv.desktop";
        "application/vnd.rn-realmedia-vbr" = "mpv.desktop";
        "application/x-matroska" = "mpv.desktop";
        "application/x-ogg" = "mpv.desktop";

        # Directories (Nautilus)
        "inode/directory" = "org.gnome.Nautilus.desktop";

        # Web & PDF (Firefox)
        "text/html" = "firefox.desktop";
        "application/xhtml+xml" = "firefox.desktop";
        "application/pdf" = "firefox.desktop";
        "x-scheme-handler/http" = "firefox.desktop";
        "x-scheme-handler/https" = "firefox.desktop";
        "x-scheme-handler/about" = "firefox.desktop";
        "x-scheme-handler/unknown" = "firefox.desktop";

        # Mail (Thunderbird)
        "x-scheme-handler/mailto" = "thunderbird.desktop";
        "message/rfc822" = "thunderbird.desktop";

        # Torrents (qBittorrent)
        "application/x-bittorrent" = "org.qbittorrent.qBittorrent.desktop";
        "x-scheme-handler/magnet" = "org.qbittorrent.qBittorrent.desktop";
      };
    };

    # Keep declarative mimeapps.list authoritative if desktop apps try to rewrite it
    configFile."mimeapps.list".force = true;
    dataFile."applications/mimeapps.list".force = true;
  };
}
