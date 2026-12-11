{
  lib,
  outputs,
  ...
}:
{
  imports = [
    ./hardware-configuration.nix

    # Phase 1: Core foundation + KDE Plasma 6 + NVIDIA + Lanzaboote
    outputs.nixosModules.core
    outputs.nixosModules.boot
    outputs.nixosModules.hardware-intel-z390
    outputs.nixosModules.hardware-nvidia
    outputs.nixosModules.desktop-plasma6
    outputs.nixosModules.audio
    outputs.nixosModules.networking

    # Phase 2: Gaming, Peripherals, Dev/RE, Virtualisation, Remote
    # Uncomment after Phase 1b (Secure Boot + Windows 11 / Riot Vanguard) is validated:
    # outputs.nixosModules.peripherals
    # outputs.nixosModules.gaming
    # outputs.nixosModules.virtualisation
    # outputs.nixosModules.dev
    # outputs.nixosModules.remote
  ];

  nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";
  networking.hostName = "desktop";

  # Phase 1a: false (systemd-boot) -> Phase 1b: true (Lanzaboote Secure Boot)
  custom.secureBoot.enable = false;

  # Hardened SSH server (key-only auth from Mac; set openFirewall = false once Tailscale is active)
  services.openssh = {
    enable = true;
    openFirewall = true;
    settings = {
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
      PermitRootLogin = "no";
    };
  };

  users.users.snow.openssh.authorizedKeys.keys = [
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
