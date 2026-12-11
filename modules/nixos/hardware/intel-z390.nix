{
  pkgs,
  ...
}:
{
  # Linux 6.18 LTS (native scarlett2 driver support for Focusrite Scarlett 4th Gen)
  boot.kernelPackages = pkgs.linuxPackages;

  hardware.cpu.intel.updateMicrocode = true;
  hardware.enableRedistributableFirmware = true;

  # SSD TRIM & Btrfs maintenance
  services.fstrim.enable = true;
  services.btrfs.autoScrub = {
    enable = true;
    interval = "monthly";
    fileSystems = [ "/" ];
  };

  # ZRAM swap (priority 100, preferred over Btrfs swapfile at priority 10)
  zramSwap = {
    enable = true;
    memoryPercent = 50;
    priority = 100;
  };
}
