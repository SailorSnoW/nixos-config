{
  outputs,
  pkgs,
  ...
}:
{
  home.packages = [
    (outputs.lib.mkGuiSandbox {
      inherit pkgs;
      pkg = pkgs.discord-phoenix-canary.override {
        commandLineArgs = [
          "--secrets"
          "file"
        ];
      };
      rwHomePaths = [
        ".local/state/discord-phoenix"
        ".local/share/discord-phoenix"
        ".cache/discord-phoenix"
      ];
      allowX11 = true;
      allowDocuments = true;
      allowCamera = true;
      sharePid = true;
      runtimeDir = "app/com.discordapp.Discord";
      runtimeLinks = [ "discord-ipc-0" ];
      dbusOwn = [ "org.mpris.MediaPlayer2.chromium.*" ];
    })
  ];
}
