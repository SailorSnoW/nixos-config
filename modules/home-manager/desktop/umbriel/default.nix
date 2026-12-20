{
  inputs,
  lib,
  pkgs,
  ...
}:
let
  umbrielPkg = inputs.umbriel.packages.${pkgs.stdenv.hostPlatform.system}.default;

  # Switch Logitech PRO X 2 DPI to 0.6x (1200 -> 720 DPI) only while osu! is focused in Umbriel,
  # keeping osu!lazer's High precision mouse disabled (1.0x) and Solaar's config.yaml untouched.
  osuDpiWatcher = pkgs.writeShellApplication {
    name = "osu-dpi-watcher";
    runtimeInputs = [
      umbrielPkg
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
in
{
  imports = [
    inputs.umbriel.homeModules.default
    ./noctalia.nix
  ];

  home.packages = [
    osuDpiWatcher
  ];

  # Dynamically drop mouse DPI to 0.6x only while osu! is focused (and Overview is closed)
  systemd.user.services.osu-dpi-watcher = {
    Unit = {
      Description = "Switch Logitech mouse DPI while osu! is focused in Umbriel";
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

  programs.umbriel = {
    enable = true;
    package = null; # Installed system-wide by NixOS `programs.umbriel`
    settings = ./config.toml;
  };
}
