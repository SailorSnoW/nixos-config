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

  # ZRAM swap (RAM-only; no unencrypted disk swap)
  zramSwap = {
    enable = true;
    memoryPercent = 50;
    priority = 100;
  };
}
