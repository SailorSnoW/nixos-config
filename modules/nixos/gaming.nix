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

  environment.systemPackages = with pkgs; [
    mangohud
    protonplus
    protonup-qt
    heroic
    lutris
    prismlauncher
    osu-lazer-bin
    cemu
    dolphin-emu
    eden
    obs-studio
    vlc
  ];
}
