{
  config,
  pkgs,
  ...
}:
{
  # Tailscale VPN
  services.tailscale.enable = true;

  networking.firewall = {
    checkReversePath = "loose";
    trustedInterfaces = [ "tailscale0" ];
    allowedUDPPorts = [ config.services.tailscale.port ];
  };

  # Sunshine game streaming (NVENC on RTX 2060 + KMS/Wayland capture)
  services.sunshine = {
    enable = true;
    autoStart = false;
    capSysAdmin = true;
    openFirewall = true;
  };

  # Wireshark packet capture (non-root for `snow`)
  programs.wireshark = {
    enable = true;
    package = pkgs.wireshark;
  };

  users.users.snow.extraGroups = [
    "wireshark"
  ];

  environment.systemPackages = with pkgs; [
    proton-vpn
    rustdesk
    nmap
    qbittorrent
    filezilla
  ];
}
