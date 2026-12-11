{
  config,
  pkgs,
  ...
}:
{
  hardware.graphics = {
    enable = true;
    enable32Bit = true;
    extraPackages = [ pkgs.nvidia-vaapi-driver ];
  };

  # Required by nvidia-vaapi-driver so Firefox's RDD process can access NVDEC
  environment.sessionVariables.MOZ_DISABLE_RDD_SANDBOX = "1";

  services.xserver.videoDrivers = [ "nvidia" ];

  # NVIDIA open kernel modules (supported on Turing RTX 2060 TU106)
  hardware.nvidia = {
    modesetting.enable = true;
    open = true;
    nvidiaSettings = true;
    powerManagement.enable = false;
    package = config.boot.kernelPackages.nvidiaPackages.stable;
  };
}
