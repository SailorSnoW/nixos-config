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

  # Wireshark packet capture (non-root for primary user)
  programs.wireshark = {
    enable = true;
    package = pkgs.wireshark;
  };

  users.users.${config.custom.user.name}.extraGroups = [ "wireshark" ];

  environment.systemPackages = with pkgs; [
    proton-vpn
    nmap
    qbittorrent
  ];
}
