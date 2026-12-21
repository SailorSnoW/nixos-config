{
  lib,
  pkgs,
  ...
}:
let
  # Host paths exposed read-only in CLI jails when present (profiles, TLS, NSS & locale data only)
  roPaths = [
    "/etc/profiles"
    "/etc/static"
    "/etc/ssl"
    "/etc/ca-certificates"
    "/etc/pki"
    "/etc/passwd"
    "/etc/group"
    "/etc/hosts"
    "/etc/resolv.conf"
    "/etc/nsswitch.conf"
    "/etc/localtime"
    "/etc/zoneinfo"
    "/etc/nix"
    "/bin"
    "/usr/bin/env"
  ];

  # Prelude shared by both CLI jails: refuse to expose $HOME through the working directory, then
  # set `cwd` and a base `bwrap_args` with no network, ephemeral $HOME & /tmp, and no session sockets.
  jailPrelude = name: ''
    cwd="$(pwd -P)"
    home_real="$(realpath "$HOME")"
    if [ "$cwd" = "/" ] || [ "$cwd" = "$home_real" ] || [[ "$home_real" == "$cwd/"* ]]; then
      echo "Error: refusing to run ${name} with CWD='$cwd' (would expose \$HOME inside the sandbox)." >&2
      echo "Change into a dedicated project directory first." >&2
      exit 2
    fi

    bwrap_args=(
      --die-with-parent
      --new-session
      --unshare-all
      --ro-bind /nix/store /nix/store
      --ro-bind /run/current-system /run/current-system
      ${lib.concatMapStringsSep "\n  " (path: "--ro-bind-try ${path} ${path}") roPaths}
      --proc /proc
      --dev /dev
      --tmpfs /tmp
      --tmpfs "$HOME"
      --unsetenv SSH_AUTH_SOCK
      --unsetenv UMBRIEL_SOCKET
      --unsetenv DBUS_SESSION_BUS_ADDRESS
      --unsetenv WAYLAND_DISPLAY
      --unsetenv DISPLAY
      --unsetenv XDG_RUNTIME_DIR
    )
  '';

  # Strict Bubblewrap CLI sandbox for untrusted binaries, scripts, or offline RE tools.
  # Offline by default (`--unshare-net`); mounts ONLY $PWD with ephemeral tmpfs $HOME & /tmp.
  sandboxRun = pkgs.writeShellApplication {
    name = "sandbox-run";
    runtimeInputs = with pkgs; [
      bubblewrap
      coreutils
    ];
    text = ''
      share_net=0
      ro_cwd=0
      extra_binds=()

      usage() {
        cat <<'EOF'
      Usage: sandbox-run [--net] [--ro-cwd] [--bind-dir DIR] [--] <command> [args...]

      Runs a command inside an isolated Bubblewrap sandbox:
        - Network disabled by default (pass --net to enable)
        - Ephemeral tmpfs $HOME and /tmp (hides ~/.ssh, browser/mail profiles, keyring, /mnt/archives)
        - Only $PWD is mounted (pass --ro-cwd for read-only)
        - Strips SSH_AUTH_SOCK, DBUS_SESSION_BUS_ADDRESS, WAYLAND_DISPLAY, DISPLAY
      EOF
      }

      while [ "$#" -gt 0 ]; do
        case "$1" in
          --net)
            share_net=1
            shift
            ;;
          --ro-cwd)
            ro_cwd=1
            shift
            ;;
          --bind-dir)
            if [ "$#" -lt 2 ]; then
              echo "Error: --bind-dir requires a directory argument" >&2
              exit 2
            fi
            extra_binds+=("$2")
            shift 2
            ;;
          -h|--help)
            usage
            exit 0
            ;;
          --)
            shift
            break
            ;;
          -*)
            echo "Error: unknown option '$1'" >&2
            usage >&2
            exit 2
            ;;
          *)
            break
            ;;
        esac
      done

      if [ "$#" -eq 0 ]; then
        usage >&2
        exit 2
      fi

      ${jailPrelude "sandbox-run"}
      if [ "$share_net" -eq 1 ]; then
        bwrap_args+=(--share-net)
      fi

      if [ "$ro_cwd" -eq 1 ]; then
        bwrap_args+=(--ro-bind "$cwd" "$cwd")
      else
        bwrap_args+=(--bind "$cwd" "$cwd")
      fi

      for dir in "''${extra_binds[@]}"; do
        resolved="$(realpath "$dir")"
        bwrap_args+=(--bind "$resolved" "$resolved")
      done

      bwrap_args+=(--chdir "$cwd")

      exec bwrap "''${bwrap_args[@]}" -- "$@"
    '';
  };

  # Bubblewrap jail for AI CLIs (`claude`, `agy`, `vibe`, etc.):
  # Grants network + $PWD + the tool's own config dir only, hiding ~/.ssh, browser/mail,
  # keyring, imap-draft-mcp, and /mnt/archives.
  aiSandbox = pkgs.writeShellApplication {
    name = "ai-sandbox";
    runtimeInputs = with pkgs; [
      bubblewrap
      coreutils
    ];
    text = ''
      if [ "$#" -eq 0 ] || [ "$1" = "-h" ] || [ "$1" = "--help" ]; then
        cat <<'EOF'
      Usage: ai-sandbox <claude|codex|agy|vibe|...> [args...]

      Runs an AI CLI inside Bubblewrap restricted to $PWD and its own state directory:
        - Blocks ~/.ssh, Firefox/Thunderbird/ProtonMail, GNOME Keyring, imap-draft-mcp, /mnt/archives
        - Strips SSH_AUTH_SOCK, DBUS_SESSION_BUS_ADDRESS, WAYLAND_DISPLAY, DISPLAY
      EOF
        exit 0
      fi

      ${jailPrelude "ai-sandbox"}
      tool="$(basename "$1")"

      bwrap_args+=(
        --share-net
        --bind "$cwd" "$cwd"
        --chdir "$cwd"
      )

      # Read-only git config (never mounts ~/.ssh or ~/.config/gh)
      for ro_rel in .config/git .gitconfig; do
        [ -e "$HOME/$ro_rel" ] && bwrap_args+=(--ro-bind "$HOME/$ro_rel" "$HOME/$ro_rel")
      done

      # Bind only the requested AI CLI's own state directory
      case "$tool" in
        claude|claude-code)
          mkdir -p "$HOME/.claude"
          bwrap_args+=(--bind "$HOME/.claude" "$HOME/.claude")
          [ -e "$HOME/.claude.json" ] && bwrap_args+=(--bind "$HOME/.claude.json" "$HOME/.claude.json")
          ;;
        codex)
          mkdir -p "$HOME/.codex"
          bwrap_args+=(--bind "$HOME/.codex" "$HOME/.codex")
          ;;
        agy|antigravity|antigravity-cli)
          mkdir -p "$HOME/.gemini"
          bwrap_args+=(--bind "$HOME/.gemini" "$HOME/.gemini")
          ;;
        vibe|mistral-vibe)
          mkdir -p "$HOME/.vibe" "$HOME/.config/mistral-vibe"
          bwrap_args+=(
            --bind "$HOME/.vibe" "$HOME/.vibe"
            --bind "$HOME/.config/mistral-vibe" "$HOME/.config/mistral-vibe"
          )
          ;;
      esac

      exec bwrap "''${bwrap_args[@]}" -- "$@"
    '';
  };
in
{
  environment.systemPackages = with pkgs; [
    bubblewrap
    xdg-dbus-proxy
    sandboxRun
    aiSandbox
  ];
}
