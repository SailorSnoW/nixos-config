{
  pkgs,
  ...
}:
let
  # Cloudflare DNS (IPv4 + IPv6) with strict DNS-over-TLS.
  # Uses systemd-resolved for clean split-DNS with Tailscale MagicDNS and ProtonVPN.
  cloudflareDns = [
    "1.1.1.1#one.one.one.one"
    "1.0.0.1#one.one.one.one"
    "2606:4700:4700::1111#one.one.one.one"
    "2606:4700:4700::1001#one.one.one.one"
  ];
in
{
  networking = {
    nftables.enable = true;

    networkmanager = {
      enable = true;
      dns = "systemd-resolved";
      wifi.scanRandMacAddress = true;
      dispatcherScripts = [
        {
          # Proton VPN uses internal WireGuard tunnel DNS (10.2.0.1) without DoT on port 853.
          # Disable DoT strictly on the VPN tunnel interface while keeping global strict DoT.
          source = pkgs.writeShellScript "protonvpn-dot-bypass" ''
            iface="$1"
            action="$2"
            case "$iface" in
              proton*|pvpn*)
                if [ "$action" = "up" ] || [ "$action" = "vpn-up" ]; then
                  ${pkgs.systemd}/bin/resolvectl dnsovertls "$iface" no || true
                fi
                ;;
            esac
          '';
          type = "basic";
        }
      ];
    };

    firewall = {
      enable = true;
      logRefusedConnections = true;
      allowPing = false;
    };

    nameservers = cloudflareDns;
  };

  services.resolved = {
    enable = true;
    settings.Resolve = {
      DNSOverTLS = "true";
      DNSSEC = "allow-downgrade";
      LLMNR = "false";
      MulticastDNS = "false";
      FallbackDNS = cloudflareDns;
    };
  };
}
