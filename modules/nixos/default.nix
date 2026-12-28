{
  core = ./core.nix;
  boot = ./boot.nix;
  hardening = ./hardening.nix;
  sandbox = ./sandbox.nix;
  audio = ./audio.nix;
  networking = ./networking.nix;
  storage = ./storage.nix;
  peripherals = ./peripherals.nix;
  gaming = ./gaming.nix;
  virtualisation = ./virtualisation.nix;
  dev = ./dev.nix;
  remote = ./remote.nix;
  mail = ./mail.nix;
  proton-drive = ./proton-drive.nix;
  hardware-intel = ./hardware/intel.nix;
  hardware-nvidia = ./hardware/nvidia.nix;
  desktop-avatar = ./desktop/avatar.nix;
  desktop-fonts = ./desktop/fonts.nix;
  desktop-sddm = ./desktop/sddm.nix;
  desktop-umbriel = ./desktop/umbriel.nix;
}
