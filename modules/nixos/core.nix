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

  # Declarative user avatar for AccountsService (SDDM, Freedesktop).
  # Updates only the Icon= line so SDDM's remembered Session= choice is preserved.
  syncAccountsServiceAvatar = pkgs.writeShellApplication {
    name = "sync-accounts-service-avatar";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.gnugrep
      pkgs.gnused
    ];
    text = ''
      install -d -m 0755 /var/lib/AccountsService/icons /var/lib/AccountsService/users
      install -m 0644 "${constants.assets.avatar}" "/var/lib/AccountsService/icons/${username}"
      user_file="/var/lib/AccountsService/users/${username}"
      if [ ! -f "$user_file" ]; then
        printf '[User]\nIcon=/var/lib/AccountsService/icons/%s\nSystemAccount=false\n' "${username}" > "$user_file"
      elif grep -q '^Icon=' "$user_file"; then
        sed -i "s|^Icon=.*|Icon=/var/lib/AccountsService/icons/${username}|" "$user_file"
      else
        printf 'Icon=/var/lib/AccountsService/icons/%s\n' "${username}" >> "$user_file"
      fi
      chmod 0644 "$user_file"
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
    extraLocaleSettings = {
      LC_ADDRESS = locale;
      LC_IDENTIFICATION = locale;
      LC_MEASUREMENT = locale;
      LC_MONETARY = locale;
      LC_NAME = locale;
      LC_NUMERIC = locale;
      LC_PAPER = locale;
      LC_TELEPHONE = locale;
      LC_TIME = locale;
    };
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

  system.activationScripts.accountsServiceAvatar.text = lib.getExe syncAccountsServiceAvatar;

  # Crisp RGB subpixel rendering for 27" 1440p IPS (HP OMEN 27q) & 23" 1080p (HP 2311)
  fonts.fontconfig = {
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
