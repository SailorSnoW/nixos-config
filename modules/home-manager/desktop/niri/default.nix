{
  pkgs,
  ...
}:
{
  imports = [
    ./noctalia.nix
  ];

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
