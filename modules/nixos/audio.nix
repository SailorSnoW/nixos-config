{
  pkgs,
  ...
}:
{
  security.rtkit.enable = true;

  services = {
    pulseaudio.enable = false;
    pipewire = {
      enable = true;
      alsa = {
        enable = true;
        support32Bit = true;
      };
      pulse.enable = true;
    };
  };

  # Provides the `pw-jack` wrapper without the deprecated global LD_LIBRARY_PATH impurity
  environment.systemPackages = [ pkgs.pipewire.jack ];

  hardware.bluetooth = {
    enable = true;
    # Keep Bluetooth radio off at boot to minimize RF proximity attack surface
    # (toggle on demand from Noctalia Control Center when needed).
    powerOnBoot = false;
  };
}
