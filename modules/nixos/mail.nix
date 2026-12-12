{
  pkgs,
  ...
}:
{
  # Mail client (Thunderbird, Wayland-ready via MOZ_ENABLE_WAYLAND=1) + headless Proton Mail Bridge.
  # Uses GNOME Keyring enabled by `programs.niri` and unlocked automatically by SDDM via PAM `login`.
  programs.thunderbird = {
    enable = true;
    languagePacks = [ "fr" ];
    preferences."intl.locale.requested" = "fr";
    preferencesStatus = "default";
  };

  services.protonmail-bridge = {
    enable = true;
    path = [
      pkgs.gnome-keyring
      pkgs.libsecret
    ];
  };

  systemd.user.services.protonmail-bridge = {
    partOf = [ "graphical-session.target" ];
    serviceConfig.RestartSec = 5;
  };
}
