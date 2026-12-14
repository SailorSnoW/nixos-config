{
  lib,
  pkgs,
  ...
}:
let
  # Switch Logitech PRO X 2 DPI to 0.6x (1200 -> 720 DPI) only while osu! is focused in Niri,
  # keeping osu!lazer's High precision mouse disabled (1.0x) and Solaar's config.yaml untouched.
  osuDpiWatcher = pkgs.writeShellApplication {
    name = "osu-dpi-watcher";
    runtimeInputs = [
      pkgs.niri
      (pkgs.python3.withPackages (
        ps: with ps; [
          pyudev
          pyyaml
          typing-extensions
        ]
      ))
    ];
    runtimeEnv = {
      PYTHONPATH = "${pkgs.solaar}/${pkgs.python3.sitePackages}";
      OSU_APP_ID = "osu!";
      OSU_DPI_MULTIPLIER = "0.6";
    };
    text = ''
      exec python3 ${./osu-dpi-watcher.py}
    '';
  };

  # Toggle Spotify as a centered floating popup on the active workspace,
  # or park it back on the dedicated "spotify" workspace without stealing focus.
  spotifyToggle = pkgs.writeShellApplication {
    name = "spotify-toggle";
    runtimeInputs = [
      pkgs.jq
      pkgs.niri
    ];
    text = ''
      workspaces_json=$(niri msg -j workspaces)
      windows_json=$(niri msg -j windows)

      mapfile -t cur_fields < <(
        jq -r '
          [ .[] | select(.is_focused) ]
          | if length == 0 then
              empty
            else
              .[0]
              | (.id | tostring),
                (.idx | tostring),
                (.name // ""),
                (.output // "")
            end
        ' <<<"$workspaces_json"
      )
      [ "''${#cur_fields[@]}" -ge 4 ] || exit 0

      cur_ws_id="''${cur_fields[0]}"
      cur_ws_idx="''${cur_fields[1]}"
      cur_ws_name="''${cur_fields[2]}"
      cur_output="''${cur_fields[3]}"

      mapfile -t win_fields < <(
        jq -r --argjson wss "$workspaces_json" '
          [ .[] | select((.app_id // "") | test("^spotify$"; "i")) ]
          | if length == 0 then
              empty
            else
              .[0] as $w
              | ([ $wss[] | select(.id == $w.workspace_id) | .output // "" ][0] // "") as $out
              | ($w.id | tostring),
                ($w.workspace_id | tostring),
                ($w.is_floating | tostring),
                $out
            end
        ' <<<"$windows_json"
      )

      # Not running yet: spawn it (Niri window-rule opens manual launches as a centered floating popup)
      if [ "''${#win_fields[@]}" -lt 4 ]; then
        niri msg action spawn -- spotify
        exit 0
      fi

      win_id="''${win_fields[0]}"
      win_ws_id="''${win_fields[1]}"
      win_floating="''${win_fields[2]}"
      win_output="''${win_fields[3]}"

      if [ "$win_ws_id" = "$cur_ws_id" ]; then
        if [ "$cur_ws_name" = "spotify" ]; then
          # Already on the dedicated "spotify" workspace: toggle between floating popup and tiled
          if [ "$win_floating" = "true" ]; then
            niri msg action move-window-to-tiling --id "$win_id"
          else
            niri msg action move-window-to-floating --id "$win_id"
            niri msg action set-window-width --id "$win_id" 1120
            niri msg action set-window-height --id "$win_id" 760
            niri msg action center-window --id "$win_id"
          fi
          niri msg action focus-window --id "$win_id"
        else
          # Currently popped up on the active workspace: park it back on "spotify" without stealing focus
          niri msg action move-window-to-workspace --window-id "$win_id" --focus false spotify
          niri msg action move-window-to-tiling --id "$win_id"
        fi
      else
        # Float before moving so the active workspace's tiled layout never shifts
        if [ "$win_floating" != "true" ]; then
          niri msg action move-window-to-floating --id "$win_id"
        fi

        # Bring Spotify to the focused workspace (cross-monitor safe: move-window-to-monitor targets
        # the destination monitor's active workspace, which is the focused workspace)
        if [ -n "$cur_output" ] && [ "$win_output" != "$cur_output" ]; then
          niri msg action move-window-to-monitor --id "$win_id" "$cur_output"
        else
          niri msg action move-window-to-workspace --window-id "$win_id" --focus false "$cur_ws_idx"
        fi

        niri msg action set-window-width --id "$win_id" 1120
        niri msg action set-window-height --id "$win_id" 760
        niri msg action center-window --id "$win_id"
        niri msg action focus-window --id "$win_id"
      fi
    '';
  };
in
{
  imports = [
    ./noctalia.nix
  ];

  home.packages = [
    osuDpiWatcher
    spotifyToggle
  ];

  # Dynamically drop mouse DPI to 0.6x only while osu! is focused (and Overview is closed)
  systemd.user.services.osu-dpi-watcher = {
    Unit = {
      Description = "Switch Logitech mouse DPI while osu! is focused in Niri";
      PartOf = [ "graphical-session.target" ];
      After = [ "graphical-session.target" ];
    };
    Service = {
      ExecStart = lib.getExe osuDpiWatcher;
      Restart = "on-failure";
      RestartSec = 2;
    };
    Install.WantedBy = [ "graphical-session.target" ];
  };

  wayland.windowManager.niri = {
    enable = true;
    package = pkgs.niri; # Kept non-null so `checkConfig` runs `niri validate` at build time
    systemd.enable = false; # Systemd units already installed system-wide by NixOS `programs.niri`
    portalPackage = null; # Managed by NixOS `programs.niri` + `xdg.portal`
    xwaylandSatellitePackage = null; # Installed system-wide in `modules/nixos/desktop/niri.nix`
    checkConfig = true;
    extraConfig = builtins.readFile ./config.kdl;
  };
}
