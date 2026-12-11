{
  pkgs,
  ...
}:
{
  services.displayManager.sddm = {
    enable = true;
    wayland.enable = true;
  };

  services.desktopManager.plasma6.enable = true;

  programs.dconf.enable = true;
  programs.firefox.enable = true;

  # System-wide Rosé Pine icons & cursors (visible to SDDM, Plasma 6, GTK, and XWayland)
  environment.systemPackages = with pkgs; [
    rose-pine-icon-theme
    rose-pine-cursor
  ];
}
