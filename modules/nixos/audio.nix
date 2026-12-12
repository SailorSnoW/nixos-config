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
    powerOnBoot = true;
    settings.General = {
      Experimental = true;
      FastConnectable = true;
    };
  };
}
