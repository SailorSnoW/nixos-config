{
  # SSD TRIM & Btrfs maintenance
  services = {
    fstrim.enable = true;
    btrfs.autoScrub = {
      enable = true;
      interval = "monthly";
      fileSystems = [ "/" ];
    };
  };

  # ZRAM swap (priority 100, preferred over Btrfs swapfile at priority 10)
  zramSwap = {
    enable = true;
    memoryPercent = 50;
    priority = 100;
  };
}
