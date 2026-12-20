{
  lib,
  stdenv,
  pkgs,
  buildFHSEnv,
  brotli,
  coreutils,
  autoPatchelfHook,
  addDriverRunpath,
  wrapGAppsHook3,
  makeDesktopItem,
  makeShellWrapper,
  mesa,
  runCommand,
  xdg-dbus-proxy,
  pname,
  version,
  src,
  passthru,
  meta,
  useFHSEnv,
}:

let
  inherit (stdenv.hostPlatform) isAarch64;
  host = if isAarch64 then "DiscordDevelopment" else "discord-phoenix";
  installPayload = ''
    mkdir -p "$app"
    brotli -dc "$src" | tar -xf - --strip-components=1 -C "$app" files
    test -x "$app/bin/${host}"
  '';
  payload =
    runCommand "${pname}-payload-${version}"
      {
        inherit pname version src;
        meta = { inherit (meta) license platforms sourceProvenance; };
        nativeBuildInputs = [ brotli ];
      }
      ''
        app="$out"
        ${installPayload}
        test -x "$app/DiscordDevelopment"
      '';
  appId = "com.discord.libdiscord";
  desktopItem = makeDesktopItem {
    name = appId;
    desktopName = "Discord Phoenix";
    genericName = "Instant Messenger";
    exec = "${pname} %u";
    icon = if isAarch64 then appId else "internet-chat";
    mimeTypes = [ "x-scheme-handler/discord" ];
    startupWMClass = appId;
    categories = [
      "Network"
      "InstantMessaging"
    ];
  };
  installDesktop = ''
    mkdir -p "$out/share"
    ln -s ${desktopItem}/share/applications "$out/share/applications"
    ln -s "$app/share/doc" "$out/share/doc"
    ${lib.optionalString isAarch64 ''
      ln -s "$app/share/icons" "$out/share/icons"
    ''}
  '';
  runtimeFor =
    p: with p; {
      linked = [
        alsa-lib
        at-spi2-core
        cairo
        cups.lib
        dbus.lib
        expat
        glib
        libgbm
        libpulseaudio
        libx11
        libxcb
        libxcomposite
        libxdamage
        libxext
        libxfixes
        libxkbcommon
        libxrandr
        nspr
        nss
        pango
        systemdLibs
      ];
      # Loaded at runtime by the host, media process and CEF helpers
      dlopen = [
        curl.out
        fontconfig
        gdk-pixbuf
        gst_all_1.gstreamer
        gtk3
        krb5.lib
        libglvnd
        libva
        libxcursor
        pciutils
        pipewire
        speechd-minimal
        vulkan-loader
        wayland
      ];
      gstPlugins = with gst_all_1; [
        gst-libav
        gst-plugins-bad
        gst-plugins-base
        gst-plugins-good
      ];
      tools = [
        pciutils
        xdg-utils
        zenity
      ];
    };
  common = {
    inherit
      pname
      version
      passthru
      meta
      ;
  };
in
if useFHSEnv then
  buildFHSEnv (
    common
    // {
      runScript = "${payload}/DiscordDevelopment";
      chdirToPwd = false;
      # Share the host PID namespace so Discord can read /proc/<pid>/{cmdline,comm} for
      # game detection (Steam, Proton, Wine, emulators). Explicit `unshareUser = true`
      # keeps a child user namespace so the kernel blocks /proc/<pid>/{root,cwd,fd/*,environ,exe,mem},
      # preventing mount-namespace escapes to ~/.ssh, browser/mail profiles, or $XDG_RUNTIME_DIR.
      unshareUser = true;
      unsharePid = false;
      unshareUts = true;
      privateTmp = true;
      targetPkgs =
        p:
        let
          runtime = runtimeFor p;
        in
        runtime.linked ++ runtime.dlopen ++ runtime.gstPlugins ++ runtime.tools ++ [ p.mesa ];
      extraPreBwrapCmds = ''
        # Hide sensitive host mount trees from Discord's FHS namespace
        ignored+=(/mnt /boot /swap)

        ${coreutils}/bin/mkdir -p \
          "$HOME/.local/state/discord-phoenix" \
          "$HOME/.local/share/discord-phoenix" \
          "$HOME/.cache/discord-phoenix"

        discord_sandbox_args=(
          --new-session
          --chdir "$HOME"
          --unsetenv SSH_AUTH_SOCK
          --unsetenv UMBRIEL_SOCKET
          --tmpfs "$HOME"
          --bind "$HOME/.local/state/discord-phoenix" "$HOME/.local/state/discord-phoenix"
          --bind "$HOME/.local/share/discord-phoenix" "$HOME/.local/share/discord-phoenix"
          --bind "$HOME/.cache/discord-phoenix" "$HOME/.cache/discord-phoenix"
        )

        for ro_rel in \
          .config/fontconfig \
          .config/gtk-3.0 \
          .config/gtk-4.0 \
          .config/dconf \
          .local/share/fonts \
          .local/share/icons \
          .local/share/themes \
          .icons; do
          [ -e "$HOME/$ro_rel" ] && discord_sandbox_args+=(--ro-bind "$HOME/$ro_rel" "$HOME/$ro_rel")
        done

        # Replace $XDG_RUNTIME_DIR with a dedicated directory (strict whitelist) so Discord
        # cannot reach Umbriel, systemd/private, pipewire-0-manager, Proton, Podman, or Keyring,
        # while still exposing discord-ipc-0 to host games via $runtime_dir/app/com.discordapp.Discord.
        runtime_dir="''${XDG_RUNTIME_DIR:-/run/user/$(${coreutils}/bin/id -u)}"
        if [ -d "$runtime_dir" ]; then
          rpc_dir="$runtime_dir/app/com.discordapp.Discord"
          ${coreutils}/bin/install -d -m 0700 "$rpc_dir"
          for entry in "''${WAYLAND_DISPLAY:-}" pipewire-0 pulse doc bus; do
            [ -n "$entry" ] && [ -L "$rpc_dir/$entry" ] && ${coreutils}/bin/rm -f "$rpc_dir/$entry"
          done
          if [ ! -e "$runtime_dir/discord-ipc-0" ] || [ -L "$runtime_dir/discord-ipc-0" ]; then
            ${coreutils}/bin/ln -sfn "app/com.discordapp.Discord/discord-ipc-0" "$runtime_dir/discord-ipc-0"
          fi

          discord_sandbox_args+=(
            --bind "$rpc_dir" "$runtime_dir"
            --setenv XDG_RUNTIME_DIR "$runtime_dir"
          )
          if [ -n "''${WAYLAND_DISPLAY:-}" ] && [ -S "$runtime_dir/$WAYLAND_DISPLAY" ]; then
            discord_sandbox_args+=(--bind "$runtime_dir/$WAYLAND_DISPLAY" "$runtime_dir/$WAYLAND_DISPLAY")
          fi
          for sock in pipewire-0 pulse doc; do
            [ -e "$runtime_dir/$sock" ] && discord_sandbox_args+=(--bind "$runtime_dir/$sock" "$runtime_dir/$sock")
          done
          if [ -n "''${DISCORD_DBUS_PROXY_SOCK:-}" ] && [ -S "$DISCORD_DBUS_PROXY_SOCK" ]; then
            discord_sandbox_args+=(
              --bind "$DISCORD_DBUS_PROXY_SOCK" "$runtime_dir/bus"
              --setenv DBUS_SESSION_BUS_ADDRESS "unix:path=$runtime_dir/bus"
              --unsetenv DISCORD_DBUS_PROXY_SOCK
            )
          else
            discord_sandbox_args+=(--unsetenv DBUS_SESSION_BUS_ADDRESS)
          fi
        else
          discord_sandbox_args+=(
            --unsetenv DBUS_SESSION_BUS_ADDRESS
            --unsetenv DISCORD_DBUS_PROXY_SOCK
          )
        fi
      '';
      extraBwrapArgs = [ ''"''${discord_sandbox_args[@]}"'' ];
      extraInstallCommands = ''
        app=${payload}
        ${installDesktop}

        mkdir -p "$out/libexec"
        mv "$out/bin/${pname}" "$out/libexec/${pname}-fhs"
        cat > "$out/bin/${pname}" <<'EOF'
        #!${pkgs.bash}/bin/bash
        set -euo pipefail

        proxy_dir=""
        proxy_pid=""
        cleanup() {
          if [ -n "$proxy_pid" ]; then
            kill "$proxy_pid" 2>/dev/null || true
          fi
          if [ -n "$proxy_dir" ] && [ -d "$proxy_dir" ]; then
            ${coreutils}/bin/rm -rf "$proxy_dir"
          fi
        }
        trap cleanup EXIT
        trap 'exit 130' INT
        trap 'exit 143' TERM

        runtime_dir="''${XDG_RUNTIME_DIR:-/run/user/$(${coreutils}/bin/id -u)}"
        if [ -n "''${DBUS_SESSION_BUS_ADDRESS:-}" ] && [ -d "$runtime_dir" ]; then
          proxy_dir="$(${coreutils}/bin/mktemp -d "$runtime_dir/bwrap-dbus-${pname}.XXXXXX")"
          proxy_sock="$proxy_dir/bus"
          ${xdg-dbus-proxy}/bin/xdg-dbus-proxy "$DBUS_SESSION_BUS_ADDRESS" "$proxy_sock" \
            --filter \
            --talk=org.freedesktop.portal.Desktop \
            --talk=org.freedesktop.portal.Documents \
            --talk=org.freedesktop.Notifications \
            --talk=org.kde.StatusNotifierWatcher \
            --own=org.mpris.MediaPlayer2.chromium.* >/dev/null 2>&1 &
          proxy_pid=$!
          for _ in $(${coreutils}/bin/seq 1 40); do
            [ -S "$proxy_sock" ] && break
            kill -0 "$proxy_pid" 2>/dev/null || break
            ${coreutils}/bin/sleep 0.05
          done
          export DISCORD_DBUS_PROXY_SOCK="$proxy_sock"
        fi

        # Keep `org.freedesktop.secrets` blocked so Discord cannot read host GNOME Keyring
        # secrets (Proton Mail Bridge, VPN, etc.); persist Discord's token in its own
        # sandboxed 0600 `secrets.json` unless the caller explicitly overrides `--secrets`.
        has_secrets_flag=0
        for arg in "$@"; do
          case "$arg" in
            --secrets|--secrets=*)
              has_secrets_flag=1
              break
              ;;
          esac
        done

        self_dir="$(${coreutils}/bin/dirname "$(${coreutils}/bin/readlink -f "$0")")"
        if [ "$has_secrets_flag" -eq 1 ]; then
          "$self_dir/../libexec/${pname}-fhs" "$@"
        else
          "$self_dir/../libexec/${pname}-fhs" --secrets file "$@"
        fi
        EOF
        chmod +x "$out/bin/${pname}"
      '';
    }
  )
else
  let
    runtime = runtimeFor pkgs;
  in
  stdenv.mkDerivation (
    common
    // {
      inherit src;
      strictDeps = true;
      dontUnpack = true;
      dontStrip = true;
      dontWrapGApps = true;
      nativeBuildInputs = [
        autoPatchelfHook
        brotli
        makeShellWrapper
        wrapGAppsHook3
      ];
      buildInputs = runtime.linked ++ runtime.dlopen ++ runtime.gstPlugins ++ [ stdenv.cc.cc.lib ];
      autoPatchelfFlags = [ "--preserve-origin" ];
      appendRunpaths = map (pkg: "${lib.getLib pkg}/lib") runtime.dlopen ++ [
        "${addDriverRunpath.driverLink}/lib"
      ];
      installPhase = ''
        runHook preInstall
        app="$out/opt/${pname}"
        ${installPayload}
        # The sandboxed helper loads OpenH264 from a memfd without a runpath
        find "$app" -type f -name discord-openh264-helper \
          -exec patchelf --add-needed libstdc++.so.6 {} \;
        ${installDesktop}
        runHook postInstall
      '';
      preFixup = ''
        mkdir -p "$out/bin"
        # Outside NixOS, host Vulkan drivers may depend on non-store libraries
        makeShellWrapper "$out/opt/${pname}/bin/${host}" "$out/bin/${pname}" \
          --run 'if [[ ! -d ${addDriverRunpath.driverLink}/share/vulkan/icd.d && -z $VK_ADD_DRIVER_FILES ]]; then
            export VK_ADD_DRIVER_FILES=${mesa}/share/vulkan/icd.d
          fi' \
          "''${gappsWrapperArgs[@]}" \
          --suffix PATH : ${lib.makeBinPath runtime.tools}
      '';
    }
  )
