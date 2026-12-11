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

  # Keyboard: AZERTY FR + Caps Lock -> Escape (Wayland / SDDM & TTY)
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

  # Declarative user avatar for AccountsService (SDDM, Freedesktop)
  # Updates only the Icon= line so SDDM's remembered Session= choice is preserved.
  system.activationScripts.accountsServiceAvatar.text = ''
    ${pkgs.coreutils}/bin/install -d -m 0755 /var/lib/AccountsService/icons /var/lib/AccountsService/users
    ${pkgs.coreutils}/bin/install -m 0644 ${../../home-manager/assets/avatar.jpg} /var/lib/AccountsService/icons/snow
    user_file="/var/lib/AccountsService/users/snow"
    if [ ! -f "$user_file" ]; then
      printf '[User]\nIcon=/var/lib/AccountsService/icons/snow\nSystemAccount=false\n' > "$user_file"
    elif ${pkgs.gnugrep}/bin/grep -q '^Icon=' "$user_file"; then
      ${pkgs.gnused}/bin/sed -i 's|^Icon=.*|Icon=/var/lib/AccountsService/icons/snow|' "$user_file"
    else
      printf 'Icon=/var/lib/AccountsService/icons/snow\n' >> "$user_file"
    fi
    ${pkgs.coreutils}/bin/chmod 0644 "$user_file"
  '';

  # Fonts (shared with macOS)
  fonts = {
    packages = with pkgs; [
      nerd-fonts.fira-code
      nerd-fonts.jetbrains-mono
      nerd-fonts.hack
      inter
      montserrat
    ];

    # Crisp RGB subpixel rendering for 27" 1440p IPS (HP OMEN 27q) & 23" 1080p (HP 2311)
    fontconfig = {
      enable = true;
      antialias = true;
      hinting = {
        enable = true;
        style = "slight";
        autohint = false;
      };
      subpixel = {
        rgba = "rgb";
        lcdfilter = "default";
      };
      defaultFonts = {
        sansSerif = [
          "Inter"
          "Noto Sans"
        ];
        serif = [ "Noto Serif" ];
        monospace = [
          "FiraCode Nerd Font Mono Ret"
          "FiraCode Nerd Font Mono"
          "Noto Sans Mono"
        ];
        emoji = [ "Noto Color Emoji" ];
      };
      # Map SemiBold/Bold queries on "FiraCode Nerd Font Mono Ret" to the real SemiBold/Bold faces
      # (Retina only ships a single Regular-weight face under the "Ret" family name).
      # Two identical rules clear both an explicit "Ret" family and the weak fallback added by 52-nixos-default-fonts.conf.
      confPackages = [
        (pkgs.writeTextDir "etc/fonts/conf.d/53-fira-code-retina-bold.conf" ''
          <?xml version="1.0"?>
          <!DOCTYPE fontconfig SYSTEM "urn:fontconfig:fonts.dtd">
          <fontconfig>
            <match target="pattern">
              <test qual="any" name="family">
                <string>FiraCode Nerd Font Mono Ret</string>
              </test>
              <test name="weight" compare="more_eq">
                <const>semibold</const>
              </test>
              <edit name="family" mode="assign" binding="same">
                <string>FiraCode Nerd Font Mono</string>
              </edit>
            </match>
            <match target="pattern">
              <test qual="any" name="family">
                <string>FiraCode Nerd Font Mono Ret</string>
              </test>
              <test name="weight" compare="more_eq">
                <const>semibold</const>
              </test>
              <edit name="family" mode="assign" binding="same">
                <string>FiraCode Nerd Font Mono</string>
              </edit>
            </match>
          </fontconfig>
        '')
      ];
    };
  };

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
