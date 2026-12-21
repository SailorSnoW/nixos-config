{
  config,
  lib,
  pkgs,
  ...
}:
let
  freeBufferPoolProfile = "Limit Free Buffer Pool On Wayland Compositors";
in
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

  # Wayland compositor + NVIDIA mitigation: prevent EGL/GBM free buffer pool from bloating VRAM on RTX 2060 (6 Go).
  # Match both `umbriel` and `.umbriel-wrapped` because the Nix package uses `makeBinaryWrapper`.
  environment.etc."nvidia/nvidia-application-profiles-rc.d/50-limit-free-buffer-pool-in-wayland-compositors.json" =
    lib.mkIf (config.programs.umbriel.enable or false) {
      text = builtins.toJSON {
        rules =
          map
            (procname: {
              pattern = {
                feature = "procname";
                matches = procname;
              };
              profile = freeBufferPoolProfile;
            })
            [
              "umbriel"
              ".umbriel-wrapped"
            ];
        profiles = [
          {
            name = freeBufferPoolProfile;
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
}
