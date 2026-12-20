{
  config,
  lib,
  pkgs,
  ...
}:
{
  hardware = {
    graphics = {
      enable = true;
      enable32Bit = true;
      extraPackages = [ pkgs.nvidia-vaapi-driver ];
    };

    # NVIDIA open kernel modules (supported on Turing RTX 2060 TU106)
    nvidia = {
      modesetting.enable = true;
      open = true;
      nvidiaSettings = true;
      powerManagement.enable = false;
      package = config.boot.kernelPackages.nvidiaPackages.stable;
    };
  };

  services.xserver.videoDrivers = [ "nvidia" ];

  environment = {
    # Wayland compositor + NVIDIA mitigation: prevent EGL/GBM free buffer pool from bloating VRAM on RTX 2060 (6 Go).
    # Match both `umbriel` and `.umbriel-wrapped` because the Nix package uses `makeBinaryWrapper`.
    etc."nvidia/nvidia-application-profiles-rc.d/50-limit-free-buffer-pool-in-wayland-compositors.json" =
      lib.mkIf config.programs.umbriel.enable {
        text = builtins.toJSON {
          rules = [
            {
              pattern = {
                feature = "procname";
                matches = "umbriel";
              };
              profile = "Limit Free Buffer Pool On Wayland Compositors";
            }
            {
              pattern = {
                feature = "procname";
                matches = ".umbriel-wrapped";
              };
              profile = "Limit Free Buffer Pool On Wayland Compositors";
            }
          ];
          profiles = [
            {
              name = "Limit Free Buffer Pool On Wayland Compositors";
              settings = [
                {
                  key = "GLVidHeapReuseRatio";
                  value = 0;
                }
              ];
            }
          ];
        };
      };
  };
}
