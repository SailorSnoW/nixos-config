{
  config,
  inputs,
  lib,
  outputs,
  pkgs,
  ...
}:
let
  noctaliaPkg = inputs.noctalia.packages.${pkgs.stdenv.hostPlatform.system}.default;

  stremioSandboxed = outputs.lib.mkGuiSandbox {
    inherit pkgs;
    pkg = pkgs.stremio-linux-shell;
    binName = "stremio";
    rwHomePaths = [
      ".stremio-server"
      ".config/stremio"
      ".cache/stremio"
      ".cache/com.stremio.Stremio"
      ".local/share/stremio"
      ".local/share/com.stremio.Stremio"
      ".local/share/Smart Code ltd"
    ];
    dbusOwn = [
      "com.stremio.Stremio"
      "org.mpris.MediaPlayer2.stremio"
      "org.mpris.MediaPlayer2.stremio.*"
    ];
  };

  # osu-lazer-bin runs in a buildFHSEnv bubblewrap sandbox that does not bind /etc/pipewire,
  # so inject a 64-sample (~1.33 ms) default PipeWire quantum via wrapper (still overridable).
  osuLazerLowLatency = pkgs.symlinkJoin {
    name = "osu-lazer-bin-${pkgs.osu-lazer-bin.version}";
    paths = [ pkgs.osu-lazer-bin ];
    nativeBuildInputs = [ pkgs.makeWrapper ];
    postBuild = ''
      rm "$out/bin/osu!"
      makeWrapper "${pkgs.osu-lazer-bin}/bin/osu!" "$out/bin/osu!" \
        --set-default PIPEWIRE_LATENCY "64/48000"
    '';
    inherit (pkgs.osu-lazer-bin) meta;
  };

  # Coordinates Noctalia (Performance profile, Caffeine idle-inhibit for controllers, DND)
  # between manual toggle (`Mod+Shift+G` / `gaming-mode toggle`) and Feral GameMode hooks.
  gamingMode = pkgs.writeShellApplication {
    name = "gaming-mode";
    runtimeInputs = [
      noctaliaPkg
      pkgs.coreutils
      pkgs.power-profiles-daemon
      pkgs.util-linux
    ];
    text = ''
      runtime_dir="''${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
      state_dir="$runtime_dir/gaming-mode"
      mkdir -p "$state_dir"

      exec 9>"$state_dir/lock"
      flock 9

      find_noctalia_display() {
        if [ -n "''${WAYLAND_DISPLAY:-}" ] && [ -S "$runtime_dir/noctalia-$WAYLAND_DISPLAY.sock" ]; then
          printf '%s\n' "$WAYLAND_DISPLAY"
          return 0
        fi
        for sock in "$runtime_dir"/noctalia-wayland-*.sock; do
          [ -S "$sock" ] || continue
          base="''${sock##*/noctalia-}"
          printf '%s\n' "''${base%.sock}"
          return 0
        done
        return 1
      }

      noctalia_msg() {
        local display
        display=$(find_noctalia_display) || return 1
        XDG_RUNTIME_DIR="$runtime_dir" WAYLAND_DISPLAY="$display" noctalia msg "$@" >/dev/null 2>&1
      }

      enable_effects() {
        if ! noctalia_msg power-set performance; then
          powerprofilesctl set performance >/dev/null 2>&1 || true
        fi
        noctalia_msg caffeine-enable || true
        noctalia_msg notification-dnd-set on || true
        noctalia_msg osd-show '{"icon":"device-gamepad-2","value":"Mode Gaming ON"}' || true
        touch "$state_dir/active"
      }

      disable_effects() {
        if ! noctalia_msg power-set balanced; then
          powerprofilesctl set balanced >/dev/null 2>&1 || true
        fi
        noctalia_msg caffeine-disable || true
        noctalia_msg notification-dnd-set off || true
        noctalia_msg osd-show '{"icon":"device-gamepad-2","value":"Mode Gaming OFF","inactive":true}' || true
        rm -f "$state_dir/active"
      }

      sync_state() {
        if [ -f "$state_dir/manual" ] || [ -f "$state_dir/gamemode" ]; then
          if [ ! -f "$state_dir/active" ]; then
            enable_effects
          fi
        else
          if [ -f "$state_dir/active" ]; then
            disable_effects
          fi
        fi
      }

      case "''${1:-toggle}" in
        on)
          touch "$state_dir/manual"
          sync_state
          ;;
        off)
          rm -f "$state_dir/manual" "$state_dir/gamemode"
          sync_state
          ;;
        toggle)
          if [ -f "$state_dir/active" ]; then
            rm -f "$state_dir/manual" "$state_dir/gamemode"
          else
            touch "$state_dir/manual"
          fi
          sync_state
          ;;
        gamemode-start)
          touch "$state_dir/gamemode"
          sync_state
          ;;
        gamemode-end)
          rm -f "$state_dir/gamemode"
          sync_state
          ;;
        status)
          if [ -f "$state_dir/active" ]; then
            echo "on"
          else
            echo "off"
          fi
          ;;
        *)
          echo "Usage: gaming-mode {toggle|on|off|status|gamemode-start|gamemode-end}" >&2
          exit 1
          ;;
      esac
    '';
  };
in
{
  programs = {
    steam = {
      enable = true;
      gamescopeSession.enable = true;
      remotePlay.openFirewall = false;
      localNetworkGameTransfers.openFirewall = false;
      extraCompatPackages = [ pkgs.proton-ge-bin ];
    };

    gamemode = {
      enable = true;
      enableRenice = true;
      settings = {
        general = {
          renice = 10;
          ioprio = 0;
          inhibit_screensaver = 1;
        };
        custom = {
          start = "${lib.getExe gamingMode} gamemode-start";
          end = "${lib.getExe gamingMode} gamemode-end";
        };
      };
    };

    gamescope.enable = true;

    obs-studio = {
      enable = true;
      plugins = [ pkgs.obs-studio-plugins.obs-vkcapture ];
    };
  };

  # Required by GameMode's polkit rules (cpugovctl / procsys-helper without password prompts)
  users.users.${config.custom.user.name}.extraGroups = [ "gamemode" ];

  environment = {
    # Prevent NVIDIA shader disk cache eviction & recompilation stutters across games
    sessionVariables = {
      __GL_SHADER_DISK_CACHE = "1";
      __GL_SHADER_DISK_CACHE_SIZE = "10737418240";
      __GL_SHADER_DISK_CACHE_SKIP_CLEANUP = "1";
    };

    systemPackages = with pkgs; [
      gamingMode
      mangohud
      protonplus
      faugus-launcher
      umu-launcher
      protontricks
      winetricks
      osuLazerLowLatency
      cemu
      dolphin-emu
      eden
      obs-studio-plugins.obs-vkcapture
      vlc
      stremioSandboxed
    ];
  };
}
