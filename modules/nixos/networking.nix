let
  # Cloudflare DNS (IPv4 + IPv6) with opportunistic DNS-over-TLS.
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
    networkmanager.enable = true;
    firewall.enable = true;
    nameservers = cloudflareDns;
  };

  services.resolved = {
    enable = true;
    settings.Resolve = {
      DNSOverTLS = "opportunistic";
      FallbackDNS = cloudflareDns;
    };
  };
}
