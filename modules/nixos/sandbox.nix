{
  pkgs,
  ...
}:
let
  # Strict Bubblewrap CLI sandbox for untrusted binaries, scripts, or offline RE tools.
  # Offline by default (`--unshare-net`); mounts ONLY $PWD with ephemeral tmpfs $HOME & /tmp.
  sandboxRun = pkgs.writeShellApplication {
    name = "sandbox-run";
    runtimeInputs = with pkgs; [
      bubblewrap
      coreutils
    ];
    text = ''
      set -euo pipefail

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

      cwd="$(pwd -P)"
      home_real="$(realpath "$HOME")"
      if [ "$cwd" = "/" ] || [ "$cwd" = "$home_real" ] || [[ "$home_real" == "$cwd/"* ]]; then
        echo "Error: refusing to run sandbox-run with CWD='$cwd' (would expose \$HOME inside the sandbox)." >&2
        echo "Change into a dedicated project or temporary directory first." >&2
        exit 2
      fi

      bwrap_args=(
        --die-with-parent
        --new-session
        --unshare-all
        --ro-bind /nix/store /nix/store
        --ro-bind /run/current-system /run/current-system
        --ro-bind-try /etc/profiles /etc/profiles
        --ro-bind-try /etc/static /etc/static
        --ro-bind-try /etc/ssl /etc/ssl
        --ro-bind-try /etc/ca-certificates /etc/ca-certificates
        --ro-bind-try /etc/pki /etc/pki
        --ro-bind-try /etc/passwd /etc/passwd
        --ro-bind-try /etc/group /etc/group
        --ro-bind-try /etc/hosts /etc/hosts
        --ro-bind-try /etc/resolv.conf /etc/resolv.conf
        --ro-bind-try /etc/nsswitch.conf /etc/nsswitch.conf
        --ro-bind-try /etc/localtime /etc/localtime
        --ro-bind-try /etc/zoneinfo /etc/zoneinfo
        --ro-bind-try /etc/nix /etc/nix
        --ro-bind-try /bin /bin
        --ro-bind-try /usr/bin/env /usr/bin/env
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
      set -euo pipefail

      if [ "$#" -eq 0 ] || [ "$1" = "-h" ] || [ "$1" = "--help" ]; then
        cat <<'EOF'
      Usage: ai-sandbox <claude|codex|agy|vibe|...> [args...]

      Runs an AI CLI inside Bubblewrap restricted to $PWD and its own state directory:
        - Blocks ~/.ssh, Firefox/Thunderbird/ProtonMail, GNOME Keyring, imap-draft-mcp, /mnt/archives
        - Strips SSH_AUTH_SOCK, DBUS_SESSION_BUS_ADDRESS, WAYLAND_DISPLAY, DISPLAY
      EOF
        exit 0
      fi

      cwd="$(pwd -P)"
      home_real="$(realpath "$HOME")"
      if [ "$cwd" = "/" ] || [ "$cwd" = "$home_real" ] || [[ "$home_real" == "$cwd/"* ]]; then
        echo "Error: refusing to run ai-sandbox with CWD='$cwd' (would expose \$HOME inside the sandbox)." >&2
        echo "Change into a dedicated project directory first." >&2
        exit 2
      fi
      tool="$(basename "$1")"

      bwrap_args=(
        --die-with-parent
        --new-session
        --unshare-all
        --share-net
        --ro-bind /nix/store /nix/store
        --ro-bind /run/current-system /run/current-system
        --ro-bind-try /etc/profiles /etc/profiles
        --ro-bind-try /etc/static /etc/static
        --ro-bind-try /etc/ssl /etc/ssl
        --ro-bind-try /etc/ca-certificates /etc/ca-certificates
        --ro-bind-try /etc/pki /etc/pki
        --ro-bind-try /etc/passwd /etc/passwd
        --ro-bind-try /etc/group /etc/group
        --ro-bind-try /etc/hosts /etc/hosts
        --ro-bind-try /etc/resolv.conf /etc/resolv.conf
        --ro-bind-try /etc/nsswitch.conf /etc/nsswitch.conf
        --ro-bind-try /etc/localtime /etc/localtime
        --ro-bind-try /etc/zoneinfo /etc/zoneinfo
        --ro-bind-try /etc/nix /etc/nix
        --ro-bind-try /bin /bin
        --ro-bind-try /usr/bin/env /usr/bin/env
        --proc /proc
        --dev /dev
        --tmpfs /tmp
        --tmpfs "$HOME"
        --bind "$cwd" "$cwd"
        --chdir "$cwd"
        --unsetenv SSH_AUTH_SOCK
        --unsetenv UMBRIEL_SOCKET
        --unsetenv DBUS_SESSION_BUS_ADDRESS
        --unsetenv WAYLAND_DISPLAY
        --unsetenv DISPLAY
        --unsetenv XDG_RUNTIME_DIR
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
