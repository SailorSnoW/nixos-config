{
  config,
  outputs,
  ...
}:
{
  imports = [
    ./hardware-configuration.nix

    # Foundation
    outputs.nixosModules.core
    outputs.nixosModules.boot
    outputs.nixosModules.hardening
    outputs.nixosModules.sandbox
    outputs.nixosModules.storage
    outputs.nixosModules.audio
    outputs.nixosModules.networking

    # Hardware
    outputs.nixosModules.hardware-intel
    outputs.nixosModules.hardware-nvidia

    # Desktop & applications
    outputs.nixosModules.desktop-avatar
    outputs.nixosModules.desktop-fonts
    outputs.nixosModules.desktop-sddm
    outputs.nixosModules.desktop-umbriel
    outputs.nixosModules.mail
    outputs.nixosModules.proton-drive
    outputs.nixosModules.peripherals
    outputs.nixosModules.gaming
    outputs.nixosModules.virtualisation
    outputs.nixosModules.dev
    outputs.nixosModules.remote
  ];

  networking.hostName = "desktop";

  custom.secureBoot.enable = true;

  # Keys allowed to log in over the Tailscale-only SSH server (see `modules/nixos/remote.nix`)
  users.users.${config.custom.user.name}.openssh.authorizedKeys.keys = [
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIACSnmC8Fw+zwhuRzilAaQm0qXuQ0t78GoawL3JzU2mo snow@MacBook-Pro-de-Lois.local"
  ];

  # Windows E: (Archives HDD "Stock") mounted read-only & non-executable by default to protect
  # against Linux ransomware and cross-OS contamination (`sudo mount -o remount,rw /mnt/archives` when needed).
  fileSystems."/mnt/archives" = {
    device = "/dev/disk/by-uuid/9C7E683F7E681474";
    fsType = "ntfs3";
    options = [
      "ro"
      "nosuid"
      "nodev"
      "noexec"
      "uid=1000"
      "gid=100"
      "dmask=027"
      "fmask=137"
      "nofail"
      "x-systemd.device-timeout=5s"
    ];
  };

  # https://nixos.org/manual/nixos/stable/options#opt-system.stateVersion
  system.stateVersion = "27.05";
}
