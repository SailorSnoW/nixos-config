{ lib }:
{
  # Wrap a Linux GUI application inside a Bubblewrap filesystem/PID/UTS sandbox
  # paired with a filtered xdg-dbus-proxy session bus.
  #
  # Guarantees:
  # - Ephemeral tmpfs $HOME exposing ONLY `rwHomePaths` (+ read-only theme/font dirs)
  # - No access to ~/.ssh, Firefox/Thunderbird/ProtonMail profiles, Keyring, or /mnt/archives
  # - No access to SSH_AUTH_SOCK, UMBRIEL_SOCKET, gcr-ssh-agent, pipewire-0-manager,
  #   org.freedesktop.secrets, or org.freedesktop.systemd1
  # - Preserves Wayland (XWayland opt-in via `allowX11`), PipeWire audio, GPU (NVIDIA/DRI),
  #   XDG Desktop Portals, Notifications, Tray icons, and MPRIS media controls.
  mkGuiSandbox =
    {
      pkgs,
      pkg,
      binName ? pkg.meta.mainProgram or pkg.pname,
      rwHomePaths ? [ ],
      allowX11 ? false,
      allowDocuments ? false,
      allowCamera ? false,
      sharePid ? false,
      runtimeDir ? null,
      runtimeLinks ? [ ],
      dbusTalk ? [
        "org.freedesktop.portal.Desktop"
        "org.freedesktop.Notifications"
        "org.kde.StatusNotifierWatcher"
      ],
      dbusOwn ? [ ],
      extraBwrapArgs ? [ ],
    }:
    let
      name = "${pkg.pname or binName}-sandboxed";

      effectiveDbusTalk = dbusTalk ++ lib.optional allowDocuments "org.freedesktop.portal.Documents";

      mkdirCmds = lib.concatMapStringsSep "\n" (rel: ''mkdir -p "$HOME/${rel}"'') rwHomePaths;

      rwBindCmds = lib.concatMapStringsSep "\n" (
        rel: ''bwrap_args+=(--bind "$HOME/${rel}" "$HOME/${rel}")''
      ) rwHomePaths;

      dbusProxyFlags =
        map (busName: "--talk=${busName}") effectiveDbusTalk ++ map (busName: "--own=${busName}") dbusOwn;

      extraArgsCmd = lib.optionalString (extraBwrapArgs != [ ]) ''
        bwrap_args+=(${lib.escapeShellArgs extraBwrapArgs})
      '';

      x11Cmd =
        if allowX11 then
          ''
            # Bind active XWayland / X11 socket if DISPLAY is set
            if [ -n "''${DISPLAY:-}" ] && [[ "$DISPLAY" == *:* ]]; then
              display_nr="''${DISPLAY#*:}"
              display_nr="''${display_nr%%.*}"
              x_sock="/tmp/.X11-unix/X''${display_nr}"
              [ -S "$x_sock" ] && bwrap_args+=(--ro-bind "$x_sock" "$x_sock")
            fi
          ''
        else
          ''
            bwrap_args+=(--unsetenv DISPLAY --unsetenv XAUTHORITY)
          '';

      runtimeDirCmd =
        if runtimeDir == null then
          ''
            bwrap_args+=(--tmpfs "$runtime_dir")
          ''
        else
          ''
            install -d -m 0700 "$runtime_dir/${runtimeDir}"
            bwrap_args+=(--bind "$runtime_dir/${runtimeDir}" "$runtime_dir")
          ''
          + lib.concatMapStrings (name: ''
            if [ ! -e "$runtime_dir/${name}" ] || [ -L "$runtime_dir/${name}" ]; then
              ln -sfn "${runtimeDir}/${name}" "$runtime_dir/${name}"
            fi
          '') runtimeLinks;

      runtimeSockets = [
        "pipewire-0"
        "pulse"
      ]
      ++ lib.optional allowDocuments "doc";

      wrapper = pkgs.writeShellApplication {
        name = binName;
        runtimeInputs = with pkgs; [
          bubblewrap
          coreutils
          xdg-dbus-proxy
        ];
        text = ''
          ${mkdirCmds}

          proxy_dir=""
          proxy_pid=""
          cleanup() {
            if [ -n "$proxy_pid" ]; then
              kill "$proxy_pid" 2>/dev/null || true
            fi
            if [ -n "$proxy_dir" ] && [ -d "$proxy_dir" ]; then
              rm -rf "$proxy_dir"
            fi
          }
          trap cleanup EXIT
          trap 'exit 130' INT
          trap 'exit 143' TERM

          runtime_dir="''${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
          proxy_sock=""

          if [ -n "''${DBUS_SESSION_BUS_ADDRESS:-}" ] && [ -d "$runtime_dir" ]; then
            proxy_dir="$(mktemp -d "$runtime_dir/bwrap-dbus-${binName}.XXXXXX")"
            proxy_sock="$proxy_dir/bus"
            xdg-dbus-proxy "$DBUS_SESSION_BUS_ADDRESS" "$proxy_sock" \
              --filter \
              ${lib.escapeShellArgs dbusProxyFlags} >/dev/null 2>&1 &
            proxy_pid=$!
            for _ in $(seq 1 40); do
              [ -S "$proxy_sock" ] && break
              kill -0 "$proxy_pid" 2>/dev/null || break
              sleep 0.05
            done
          fi

          bwrap_args=(
            --die-with-parent
            --new-session
            ${if sharePid then "--unshare-user" else "--unshare-pid"}
            --unshare-uts
            --ro-bind /nix/store /nix/store
            --ro-bind /run/current-system /run/current-system
            --ro-bind-try /run/opengl-driver /run/opengl-driver
            --ro-bind-try /run/opengl-driver-32 /run/opengl-driver-32
            --ro-bind /etc /etc
            --proc /proc
            --dev /dev
            --ro-bind /sys /sys
            --dev-bind-try /dev/dri /dev/dri
            --dev-bind-try /dev/snd /dev/snd
            --tmpfs /tmp
            --tmpfs "$HOME"
            --chdir "$HOME"
            --unsetenv SSH_AUTH_SOCK
            --unsetenv UMBRIEL_SOCKET
          )

          # Bind NVIDIA GPU device nodes if present
          for dev in /dev/nvidia*${lib.optionalString allowCamera " /dev/video*"}; do
            [ -e "$dev" ] && bwrap_args+=(--dev-bind "$dev" "$dev")
          done

          # Bind the resolved `/etc/resolv.conf` target (e.g. `/run/systemd/resolve/stub-resolv.conf`
          # on NixOS with systemd-resolved) so DNS works inside `--ro-bind /etc /etc` without exposing
          # `/run/systemd/resolve/io.systemd.Resolve.Monitor` (host-wide DNS query monitoring).
          if [ -r /etc/resolv.conf ]; then
            resolv_real="$(realpath /etc/resolv.conf)"
            case "$resolv_real" in
              /etc/* | /nix/store/*) ;;
              *) bwrap_args+=(--ro-bind-try "$resolv_real" "$resolv_real") ;;
            esac
          fi

          ${x11Cmd}

          # Minimal XDG_RUNTIME_DIR: Wayland, PipeWire/Pulse, and filtered D-Bus only
          if [ -d "$runtime_dir" ]; then
            ${runtimeDirCmd}
            bwrap_args+=(--setenv XDG_RUNTIME_DIR "$runtime_dir")
            if [ -n "''${WAYLAND_DISPLAY:-}" ] && [ -S "$runtime_dir/$WAYLAND_DISPLAY" ]; then
              bwrap_args+=(--bind "$runtime_dir/$WAYLAND_DISPLAY" "$runtime_dir/$WAYLAND_DISPLAY")
            fi
            for sock in ${lib.escapeShellArgs runtimeSockets}; do
              [ -e "$runtime_dir/$sock" ] && bwrap_args+=(--bind "$runtime_dir/$sock" "$runtime_dir/$sock")
            done
            if [ -n "$proxy_sock" ] && [ -S "$proxy_sock" ]; then
              bwrap_args+=(
                --bind "$proxy_sock" "$runtime_dir/bus"
                --setenv DBUS_SESSION_BUS_ADDRESS "unix:path=$runtime_dir/bus"
              )
            else
              bwrap_args+=(--unsetenv DBUS_SESSION_BUS_ADDRESS)
            fi
          else
            bwrap_args+=(--unsetenv DBUS_SESSION_BUS_ADDRESS)
          fi

          # Read-only font & GTK/cursor theme configuration
          for ro_rel in \
            .config/fontconfig \
            .config/gtk-3.0 \
            .config/gtk-4.0 \
            .config/dconf \
            .local/share/fonts \
            .local/share/icons \
            .local/share/themes \
            .icons; do
            [ -e "$HOME/$ro_rel" ] && bwrap_args+=(--ro-bind "$HOME/$ro_rel" "$HOME/$ro_rel")
          done

          # App-specific persistent state directories
          ${rwBindCmds}
          ${extraArgsCmd}

          bwrap "''${bwrap_args[@]}" -- "${pkg}/bin/${binName}" "$@"
        '';
      };
    in
    pkgs.runCommand name
      {
        meta = (pkg.meta or { }) // {
          mainProgram = binName;
        };
      }
      ''
        mkdir -p "$out/bin"
        ln -s "${wrapper}/bin/${binName}" "$out/bin/${binName}"

        if [ -d "${pkg}/share" ]; then
          mkdir -p "$out/share"
          for item in "${pkg}/share"/*; do
            [ -e "$item" ] || continue
            base="$(basename "$item")"
            if [ "$base" = "applications" ] || [ "$base" = "dbus-1" ]; then
              cp -rL "$item" "$out/share/$base"
              chmod -R u+w "$out/share/$base"
              find "$out/share/$base" -type f \( -name '*.desktop' -o -name '*.service' \) \
                -exec sed -i "s|${pkg}/bin/${binName}|$out/bin/${binName}|g" {} +
            else
              ln -s "$item" "$out/share/$base"
            fi
          done
        fi
      '';
}
