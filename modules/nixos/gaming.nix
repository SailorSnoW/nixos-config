{
  pkgs,
  ...
}:
{
  programs.steam = {
    enable = true;
    gamescopeSession.enable = true;
    remotePlay.openFirewall = true;
    localNetworkGameTransfers.openFirewall = true;
    extraCompatPackages = [ pkgs.proton-ge-bin ];
  };

  programs.gamemode.enable = true;
  programs.gamescope.enable = true;

  programs.obs-studio = {
    enable = true;
    plugins = [ pkgs.obs-studio-plugins.obs-vkcapture ];
  };

  environment.systemPackages = with pkgs; [
    mangohud
    protonplus
    faugus-launcher
    umu-launcher
    protontricks
    winetricks
    osu-lazer-bin
    cemu
    dolphin-emu
    eden
    obs-studio-plugins.obs-vkcapture
    vlc
    stremio-linux-shell
  ];
}
