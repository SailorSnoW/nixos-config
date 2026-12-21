{
  # `noctalia msg` wrapper for scripts that may run outside the Wayland session environment
  # (GameMode hooks, darkman, SSH): resolves the running shell's IPC socket
  # (`$XDG_RUNTIME_DIR/noctalia-<display>.sock`), falling back to the first one that answers.
  # Exits 1 when no Noctalia instance is reachable.
  mkNoctaliaMsg =
    {
      pkgs,
      noctalia,
    }:
    pkgs.writeShellApplication {
      name = "noctalia-msg";
      runtimeInputs = [
        noctalia
        pkgs.coreutils
      ];
      text = ''
        XDG_RUNTIME_DIR="''${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
        export XDG_RUNTIME_DIR

        if [ -z "''${WAYLAND_DISPLAY:-}" ] || [ ! -S "$XDG_RUNTIME_DIR/noctalia-$WAYLAND_DISPLAY.sock" ]; then
          display=""
          for sock in "$XDG_RUNTIME_DIR"/noctalia-wayland-*.sock; do
            [ -S "$sock" ] || continue
            candidate="''${sock##*/noctalia-}"
            candidate="''${candidate%.sock}"
            if WAYLAND_DISPLAY="$candidate" noctalia msg theme-mode-get >/dev/null 2>&1; then
              display="$candidate"
              break
            fi
          done
          [ -n "$display" ] || exit 1
          export WAYLAND_DISPLAY="$display"
        fi

        exec noctalia msg "$@"
      '';
    };
}
