{
  lib,
  stdenv,
  stdenvNoCC,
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
  patchelf,
  runCommand,
  shared-mime-info,
  xdg-dbus-proxy,
  common,
  payloadAttrs,
  desktopName,
  launcher,
  commandLineArgs,
  wrapperArgs,
  useFHSEnv,
}:

let
  inherit (stdenv.hostPlatform) isAarch64;
  inherit (addDriverRunpath) driverLink;
  inherit (common) pname;
  isDefault = pname == "discord-phoenix";
  appId = "com.discord.libdiscord";
  desktopId = if isDefault then appId else pname;

  # The FHS root hides the host's themes, fonts and spelling dictionaries
  hostData = [
    "cursors"
    "fonts"
    "hunspell"
    "icons"
    "myspell"
    "pixmaps"
  ];

  installPayload = ''
    mkdir -p "$app"
    brotli -dc "$src" | tar -xf - --strip-components=1 -C "$app" files
    # Some releases name the host after the channel launcher
    if [[ ! -x "$app/bin/discord-phoenix" ]]; then
      test -x "$app/bin/${launcher}"
      ln -s "${launcher}" "$app/bin/discord-phoenix"
    fi
  ''
  + lib.optionalString (!isAarch64) ''
    # x64 embeds the ARM distro's 256px icon alongside other PNGs of that size
    iconDir="$app/share/icons/hicolor/256x256/apps"
    mkdir -p "$iconDir"
    ${pkgs.buildPackages.python3.interpreter} - "$app/bin/discord-phoenix" "$iconDir/${desktopId}.png" <<'PY'
    import hashlib
    import mmap
    import re
    import sys
    from pathlib import Path

    icon_hash = "dcc1ecc14eef35bd1e518b9e1e1aaa0babe60bdf462d69d53de94d1b02f2d0fd"
    header = rb"\x89PNG\r\n\x1a\n\x00\x00\x00\rIHDR" + (256).to_bytes(4, "big") * 2
    with open(sys.argv[1], "rb") as f, mmap.mmap(f.fileno(), 0, access=mmap.ACCESS_READ) as host:
        for match in re.finditer(header + rb".*?IEND\xaeB\x60\x82", host, re.DOTALL):
            png = match[0]
            if hashlib.sha256(png).hexdigest() == icon_hash:
                Path(sys.argv[2]).write_bytes(png)
                break
        else:
            sys.exit("Discord Phoenix icon not found")
    PY
  '';
  desktopItem = makeDesktopItem {
    name = desktopId;
    inherit desktopName;
    genericName = "Instant Messenger";
    exec = "${pname} %u";
    icon = if isAarch64 then appId else desktopId;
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
    ${
      if isDefault then
        ''
          ln -s "$app/share/doc" "$out/share/doc"
        ''
      else
        ''
          mkdir -p "$out/share/doc"
          ln -s "$app/share/doc" "$out/share/doc/${pname}"
        ''
    }
    ln -s "$app/share/icons" "$out/share/icons"
  '';

  runtimeFor =
    p:
    with p;
    let
      linked = [
        alsa-lib
        at-spi2-core
        cairo
        cups.lib
        dbus.lib
        expat
        libgbm
        libx11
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
        glib # The video codec probe opens GLib and GObject by name
        # Phoenix opens libgstva and libgstapp by name during video playback
        gst_all_1.gst-plugins-bad
        gst_all_1.gst-plugins-base
        gst_all_1.gstreamer
        gtk3
        krb5.lib
        libglvnd
        # Also linked by the media engine, but CEF loads it by name
        libpulseaudio
        libva
        libxcb # The host opens XCB independently of CEF
        libxcursor
        pciutils # CEF loads libpci.so.3, not the lspci command
        pipewire
        speechd-minimal
        vulkan-loader
        wayland
      ];
      plugins = [
        glib-networking
        gst_all_1.gst-libav
        gst_all_1.gst-plugins-good
      ];
    in
    {
      inherit dlopen plugins;
      libraries = linked ++ dlopen;
      tools = [
        xdg-utils
        zenity
      ];
    };

  fhs = buildFHSEnv (
    finalAttrs:
    let
      attrs = payloadAttrs finalAttrs;
      payload = runCommand attrs.name (attrs // { nativeBuildInputs = [ brotli ]; }) ''
        app="$out"
        ${installPayload}
      '';
    in
    common
    // {
      passthru = common.passthru // {
        inherit payload;
        tests.noFHSEnv = native;
      };
      runScript = lib.escapeShellArgs ([ "${payload}/bin/discord-phoenix" ] ++ commandLineArgs);
      chdirToPwd = false;
      # Share the host PID namespace so Discord can read /proc/<pid>/{cmdline,comm} for
      # game detection (Steam, Proton, Wine, emulators). Explicit `unshareUser = true`
      # keeps a child user namespace so the kernel blocks /proc/<pid>/{root,cwd,fd/*,environ,exe,mem},
      # preventing mount-namespace escapes to ~/.ssh, browser/mail profiles, or $XDG_RUNTIME_DIR.
      unshareUser = true;
      unsharePid = false;
      unshareUts = true;
      privateTmp = true;
      profile = ''
        # iana-time-zone reads only the first link, not buildFHSEnv's indirection
        if [[ -L /.host-etc/localtime ]]; then
          ln -sfn "$(readlink /.host-etc/localtime)" /etc/localtime
        fi
        export TZDIR=/usr/share/zoneinfo
        # Keep dconf's giomodule.cache separate from glib-networking's
        export GIO_EXTRA_MODULES=${pkgs.dconf.lib}/lib/gio/modules:/usr/lib/gio/modules''${GIO_EXTRA_MODULES:+:$GIO_EXTRA_MODULES}
      '';
      # Mount points under the read-only /usr for non-NixOS hosts
      extraBuildCommands = ''
        for dir in ${lib.escapeShellArgs hostData}; do
          mkdir -p "$out/usr/share/$dir"
        done
        touch "$out/usr/lib64/os-release"
      '';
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
      extraBwrapArgs = [
        ''"''${discord_sandbox_args[@]}"''
        "--ro-bind-try /etc/timezone /etc/timezone"
        "--ro-bind-try /usr/lib/os-release /usr/lib64/os-release"
      ]
      ++ map (dir: "--ro-bind-try /usr/share/${dir} /usr/share/${dir}") hostData;
      targetPkgs =
        p:
        let
          runtime = runtimeFor p;
        in
        runtime.libraries
        ++ runtime.plugins
        ++ runtime.tools
        ++ [
          # CEF uses GSettings for desktop preferences and proxy discovery
          p.gsettings-desktop-schemas
          p.mesa
          p.shared-mime-info
          p.tzdata.out
          p.xkeyboard-config
        ];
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
  );

  runtime = runtimeFor pkgs;
  nativePayload =
    finalAttrs:
    stdenv.mkDerivation (
      payloadAttrs finalAttrs
      // {
        strictDeps = true;
        dontUnpack = true;
        dontStrip = true;
        nativeBuildInputs = [
          autoPatchelfHook
          brotli
          patchelf
        ];
        buildInputs = runtime.libraries ++ [ stdenv.cc.cc.lib ];
        autoPatchelfFlags = [ "--preserve-origin" ];
        appendRunpaths = map (pkg: "${lib.getLib pkg}/lib") runtime.dlopen ++ [
          "${driverLink}/lib"
        ];
        installPhase = ''
          runHook preInstall
          app="$out"
          ${installPayload}
          # The sandboxed helper loads OpenH264 from a memfd without a runpath
          helper="$app/lib/discord-phoenix/discord-openh264-helper"
          if [[ -x "$helper" ]]; then
            patchelf --add-needed libstdc++.so.6 "$helper"
          fi
          runHook postInstall
        '';
      }
    );

  native = stdenvNoCC.mkDerivation (
    finalAttrs:
    let
      payload = nativePayload finalAttrs;
    in
    common
    // {
      passthru = common.passthru // {
        inherit payload;
      };
      strictDeps = true;
      dontUnpack = true;
      dontWrapGApps = true;
      nativeBuildInputs = [
        makeShellWrapper
        wrapGAppsHook3
      ];
      buildInputs = runtime.dlopen ++ runtime.plugins;
      installPhase = ''
        runHook preInstall
        mkdir -p "$out/bin" "$out/opt"
        app=${payload}
        ln -s "$app" "$out/opt/${pname}"
        ${installDesktop}
        runHook postInstall
      '';
      preFixup = ''
        # Host drivers outside NixOS may need libraries outside the Nix closure
        makeShellWrapper "${payload}/bin/discord-phoenix" "$out/bin/${pname}" \
          --run '
            if [[ ! -d ${driverLink}/share/vulkan/icd.d &&
                  ! -v VK_DRIVER_FILES && ! -v VK_ICD_FILENAMES && ! -v VK_ADD_DRIVER_FILES ]]; then
              export VK_DRIVER_FILES=${mesa}/share/vulkan/icd.d
              if [[ ! -v VK_IMPLICIT_LAYER_PATH && ! -v VK_ADD_IMPLICIT_LAYER_PATH ]]; then
                export VK_ADD_IMPLICIT_LAYER_PATH=${mesa}/share/vulkan/implicit_layer.d
              fi
            fi
            if [[ ! -d ${driverLink}/share/glvnd/egl_vendor.d &&
                  ! -v __EGL_VENDOR_LIBRARY_DIRS && ! -v __EGL_VENDOR_LIBRARY_FILENAMES ]]; then
              export __EGL_VENDOR_LIBRARY_DIRS=${mesa}/share/glvnd/egl_vendor.d
            fi
            if [[ ! -d ${driverLink}/lib/dri && ! -v LIBVA_DRIVERS_PATH ]]; then
              # Keep non-Mesa drivers such as Intel iHD visible on other distros
              export LIBVA_DRIVERS_PATH=${mesa}/lib/dri:/usr/lib/dri:/usr/lib64/dri:/usr/lib/${stdenv.hostPlatform.parsed.cpu.name}-linux-gnu/dri
            fi
          ' \
          "''${gappsWrapperArgs[@]}" \
          --suffix XDG_DATA_DIRS : ${shared-mime-info}/share \
          ${wrapperArgs} \
          --suffix PATH : ${lib.makeBinPath runtime.tools}
      '';
    }
  );
in
if useFHSEnv then fhs else native
