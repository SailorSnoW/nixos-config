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
