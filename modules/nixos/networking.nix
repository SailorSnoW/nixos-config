{
  networking.networkmanager.enable = true;
  networking.firewall.enable = true;

  # Cloudflare DNS (IPv4 + IPv6) with opportunistic DNS-over-TLS.
  # Uses systemd-resolved for clean split-DNS with Tailscale MagicDNS and ProtonVPN.
  networking.nameservers = [
    "1.1.1.1#one.one.one.one"
    "1.0.0.1#one.one.one.one"
    "2606:4700:4700::1111#one.one.one.one"
    "2606:4700:4700::1001#one.one.one.one"
  ];

  services.resolved = {
    enable = true;
    settings.Resolve = {
      DNSOverTLS = "opportunistic";
      FallbackDNS = [
        "1.1.1.1#one.one.one.one"
        "1.0.0.1#one.one.one.one"
        "2606:4700:4700::1111#one.one.one.one"
        "2606:4700:4700::1001#one.one.one.one"
      ];
    };
  };
}
