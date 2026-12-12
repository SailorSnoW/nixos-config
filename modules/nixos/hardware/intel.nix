{
  pkgs,
  ...
}:
{
  # Linux LTS kernel (native scarlett2 driver support for Focusrite Scarlett 4th Gen)
  boot.kernelPackages = pkgs.linuxPackages;

  hardware = {
    cpu.intel.updateMicrocode = true;
    enableRedistributableFirmware = true;
  };
}
