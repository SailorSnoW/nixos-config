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
    outputs.nixosModules.storage
    outputs.nixosModules.audio
    outputs.nixosModules.networking

    # Hardware
    outputs.nixosModules.hardware-intel
    outputs.nixosModules.hardware-nvidia

    # Desktop & applications
    outputs.nixosModules.desktop-sddm
    outputs.nixosModules.desktop-niri
    outputs.nixosModules.mail
    outputs.nixosModules.peripherals
    outputs.nixosModules.gaming
    outputs.nixosModules.virtualisation
    outputs.nixosModules.dev
    outputs.nixosModules.remote
  ];

  networking.hostName = "desktop";

  custom.secureBoot.enable = true;

  # Hardened SSH server (key-only auth, reachable only via Tailscale `tailscale0`)
  services.openssh = {
    enable = true;
    openFirewall = false;
    settings = {
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
      PermitRootLogin = "no";
    };
  };

  users.users.${config.custom.user.name}.openssh.authorizedKeys.keys = [
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIACSnmC8Fw+zwhuRzilAaQm0qXuQ0t78GoawL3JzU2mo snow@MacBook-Pro-de-Lois.local"
  ];

  # Btrfs swapfile (16 Go on @swap subvolume; lower priority than zramSwap)
  swapDevices = [
    {
      device = "/swap/swapfile";
      priority = 10;
    }
  ];

  # Windows E: (Archives HDD "Stock") mounted in RW via ntfs3; C: and D: stay isolated.
  fileSystems."/mnt/archives" = {
    device = "/dev/disk/by-uuid/9C7E683F7E681474";
    fsType = "ntfs3";
    options = [
      "rw"
      "uid=1000"
      "gid=100"
      "dmask=022"
      "fmask=133"
      "nofail"
      "x-systemd.device-timeout=5s"
    ];
  };

  # https://nixos.org/manual/nixos/stable/options#opt-system.stateVersion
  system.stateVersion = "27.05";
}
