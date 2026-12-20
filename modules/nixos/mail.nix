{
  pkgs,
  ...
}:
{
  # Headless Proton Mail Bridge user service for local IMAP/SMTP (`127.0.0.1:1143` / `1025`).
  # Uses GNOME Keyring enabled in `desktop/umbriel.nix` and unlocked automatically by SDDM via PAM `login`.
  # Thunderbird itself is managed declaratively via Home Manager (`outputs.homeModules.thunderbird`)
  # so user policies, extensions, and Rosé Pine CSS stay self-contained without
  # `/etc/thunderbird/policies/policies.json` shadowing Home Manager's wrapped policies.
  services.protonmail-bridge = {
    enable = true;
    path = [
      pkgs.gnome-keyring
      pkgs.libsecret
    ];
  };

  systemd.user.services.protonmail-bridge = {
    partOf = [ "graphical-session.target" ];
    serviceConfig = {
      RestartSec = 5;
      NoNewPrivileges = true;
      LockPersonality = true;
      RestrictRealtime = true;
      RestrictSUIDSGID = true;
      RestrictAddressFamilies = [
        "AF_UNIX"
        "AF_INET"
        "AF_INET6"
        "AF_NETLINK"
      ];
      SystemCallArchitectures = "native";
      UMask = "0077";
    };
  };
}
