# Add your reusable NixOS modules to this directory, on their own file (https://nixos.wiki/wiki/Module).
{
  # Phase 1 - Core & Desktop foundation
  core = import ./core.nix;
  boot = import ./boot.nix;
  audio = import ./audio.nix;
  networking = import ./networking.nix;
  hardware-intel-z390 = import ./hardware/intel-z390.nix;
  hardware-nvidia = import ./hardware/nvidia.nix;
  desktop-plasma6 = import ./desktop/plasma6.nix;

  # Phase 2 - Gaming, Peripherals, Dev/RE, Virtualisation, Remote
  peripherals = import ./peripherals.nix;
  gaming = import ./gaming.nix;
  virtualisation = import ./virtualisation.nix;
  dev = import ./dev.nix;
  remote = import ./remote.nix;
}
