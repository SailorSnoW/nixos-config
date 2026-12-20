{
  config,
  lib,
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
    outputs.nixosModules.desktop-sddm
    outputs.nixosModules.desktop-umbriel
    outputs.nixosModules.mail
    outputs.nixosModules.peripherals
    outputs.nixosModules.gaming
    outputs.nixosModules.virtualisation
    outputs.nixosModules.dev
    outputs.nixosModules.remote
  ];

  networking.hostName = "desktop";

  custom.secureBoot.enable = true;

  # Hardened SSH server (declarative key-only auth, reachable only via Tailscale `tailscale0`)
  services.openssh = {
    enable = true;
    openFirewall = false;
    # Block user-writable ~/.ssh/authorized_keys so malware cannot persist via SSH
    authorizedKeysFiles = lib.mkForce [ "/etc/ssh/authorized_keys.d/%u" ];
    settings = {
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
      PermitRootLogin = "no";
      AllowUsers = [ config.custom.user.name ];
      AllowTcpForwarding = "no";
      AllowAgentForwarding = "no";
      X11Forwarding = false;
      MaxAuthTries = 3;
      LoginGraceTime = 30;
      ClientAliveInterval = 300;
      ClientAliveCountMax = 2;
    };
  };

  users.users.${config.custom.user.name}.openssh.authorizedKeys.keys = [
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIACSnmC8Fw+zwhuRzilAaQm0qXuQ0t78GoawL3JzU2mo snow@MacBook-Pro-de-Lois.local"
  ];

  # Avoid plaintext RAM leakage to unencrypted disk swap; rely strictly on RAM-only zramSwap
  swapDevices = [ ];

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
