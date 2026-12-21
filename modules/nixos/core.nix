{
  config,
  lib,
  outputs,
  pkgs,
  ...
}:
let
  inherit (outputs.lib) constants;
  username = config.custom.user.name;
  locale = "fr_FR.UTF-8";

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
  nix.gc.dates = "weekly";

  # Time & Locale (RTC in UTC; Windows 11 must have RealTimeIsUniversal=1)
  time = {
    timeZone = "Europe/Paris";
    hardwareClockInLocalTime = false;
  };

  i18n = {
    defaultLocale = locale;
    extraLocaleSettings = lib.genAttrs [
      "LC_ADDRESS"
      "LC_IDENTIFICATION"
      "LC_MEASUREMENT"
      "LC_MONETARY"
      "LC_NAME"
      "LC_NUMERIC"
      "LC_PAPER"
      "LC_TELEPHONE"
      "LC_TIME"
    ] (_: locale);
  };

  # Keyboard: AZERTY FR + Caps Lock -> Escape (Wayland / SDDM & TTY)
  services.xserver.xkb = {
    layout = "fr";
    options = "caps:escape";
  };
  console.useXkbConfig = true;

  users.users.${username} = {
    isNormalUser = true;
    uid = 1000;
    description = config.custom.user.description;
    shell = pkgs.zsh;
    extraGroups = [
      "wheel"
      "networkmanager"
    ];
  };

  # SSH client: prefer post-quantum key exchange
  programs.ssh.extraConfig = ''
    ${constants.ssh.pqKex}
  '';

  environment.systemPackages = with pkgs; [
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
