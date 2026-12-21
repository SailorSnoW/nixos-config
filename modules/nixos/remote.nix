{
  config,
  lib,
  pkgs,
  ...
}:
{
  # Tailscale VPN
  services.tailscale.enable = true;

  # Sandbox tailscaled
  systemd.services.tailscaled.serviceConfig = {
    ProtectHome = true;
    ProtectKernelLogs = true;
    ProtectClock = true;
    ProtectKernelModules = true;
    PrivateTmp = true;
    RestrictRealtime = true;
    LockPersonality = true;
    RestrictSUIDSGID = true;
    SystemCallArchitectures = "native";
  };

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

  networking.firewall = {
    checkReversePath = "loose";
    # Expose only SSH over Tailscale instead of trusting all ports on tailscale0
    interfaces.tailscale0.allowedTCPPorts = [ 22 ];
    allowedUDPPorts = [ config.services.tailscale.port ];
  };

  # Wireshark packet capture (invoke via `sudo dumpcap` / `sudo tcpdump` on demand
  # instead of granting permanent CAP_NET_RAW/CAP_NET_ADMIN to user `snow`)
  programs.wireshark = {
    enable = true;
    package = pkgs.wireshark;
  };

  environment.systemPackages = with pkgs; [
    proton-vpn
    nmap
    qbittorrent
  ];
}
