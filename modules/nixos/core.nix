{
  outputs,
  pkgs,
  ...
}:
let
  rebootToWindows = pkgs.writeShellApplication {
    name = "reboot-to-windows";
    runtimeInputs = [
      pkgs.efibootmgr
      pkgs.gnused
    ];
    text = ''
      boot_id=$(efibootmgr | sed -n '/Windows Boot Manager/I{s/^Boot\([0-9A-Fa-f]\{4\}\).*/\1/p;q;}')
      if [[ -z "$boot_id" ]]; then
        echo "Error: could not find 'Windows Boot Manager' entry in efibootmgr output." >&2
        exit 1
      fi

      echo "Setting next EFI boot entry to Boot$boot_id (Windows Boot Manager)..."
      sudo efibootmgr --bootnext "$boot_id"
      systemctl reboot
    '';
  };
in
{
  # Nix configuration (aligned with hosts/darwin)
  nix = {
    settings = {
      experimental-features = [
        "nix-command"
        "flakes"
      ];
      trusted-users = [
        "root"
        "snow"
      ];
      http-connections = 50;
      warn-dirty = false;
      accept-flake-config = false;
    };

    optimise.automatic = true;

    gc = {
      automatic = true;
      dates = "weekly";
      options = "--delete-older-than 30d";
    };
  };

  # Nixpkgs configuration
  nixpkgs = {
    config.allowUnfree = true;
    overlays = [
      outputs.overlays.additions
      outputs.overlays.modifications
    ];
  };

  # Time & Locale (RTC in UTC; Windows 11 must have RealTimeIsUniversal=1)
  time = {
    timeZone = "Europe/Paris";
    hardwareClockInLocalTime = false;
  };

  i18n = {
    defaultLocale = "fr_FR.UTF-8";
    extraLocaleSettings = {
      LC_ADDRESS = "fr_FR.UTF-8";
      LC_IDENTIFICATION = "fr_FR.UTF-8";
      LC_MEASUREMENT = "fr_FR.UTF-8";
      LC_MONETARY = "fr_FR.UTF-8";
      LC_NAME = "fr_FR.UTF-8";
      LC_NUMERIC = "fr_FR.UTF-8";
      LC_PAPER = "fr_FR.UTF-8";
      LC_TELEPHONE = "fr_FR.UTF-8";
      LC_TIME = "fr_FR.UTF-8";
    };
  };

  # Keyboard: AZERTY FR + Caps Lock -> Escape (Plasma 6 Wayland & TTY)
  services.xserver.xkb = {
    layout = "fr";
    options = "caps:escape";
  };
  console.useXkbConfig = true;

  # User configuration
  programs.zsh.enable = true;

  users.users.snow = {
    isNormalUser = true;
    uid = 1000;
    description = "SnoW";
    shell = pkgs.zsh;
    extraGroups = [
      "wheel"
      "networkmanager"
    ];
  };

  # Fonts (shared with macOS)
  fonts.packages = with pkgs; [
    nerd-fonts.fira-code
    nerd-fonts.jetbrains-mono
    nerd-fonts.hack
    inter
    montserrat
  ];

  # SSH client: post-quantum key exchange first (no incoming SSH server)
  programs.ssh.extraConfig = ''
    KexAlgorithms ^mlkem768x25519-sha256,sntrup761x25519-sha512
  '';

  # Base system packages
  environment.systemPackages = with pkgs; [
    git
    curl
    wget
    ripgrep
    jq
    btrfs-progs
    compsize
    efibootmgr
    sbctl
    pciutils
    usbutils
    lshw
    rebootToWindows
  ];
}
