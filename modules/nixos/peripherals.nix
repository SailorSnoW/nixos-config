{
  pkgs,
  ...
}:
{
  # Logitech LIGHTSPEED wireless devices (Solaar + udev rules) & mouse configuration (Piper)
  programs.solaar.enable = true;
  services.ratbagd.enable = true;

  # Drawing tablet (osu! / creative)
  hardware.opentabletdriver = {
    enable = true;
    daemon.enable = true;
  };

  # Game controllers udev rules (including DualSense via hid-playstation)
  hardware.steam-hardware.enable = true;

  environment.systemPackages = with pkgs; [
    # Focusrite Scarlett 4th Gen mixer/control GUI (native kernel scarlett2 driver)
    alsa-scarlett-gui
    # GUI for libratbag / Logitech mice
    piper
  ];
}
