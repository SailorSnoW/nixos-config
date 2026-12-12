{
  virtualisation = {
    # Rootless Podman with Docker CLI compatibility (no root daemon, no `docker` group,
    # no `net.ipv4.ip_forward = 1`, no iptables firewall bypass).
    podman = {
      enable = true;
      dockerCompat = true;
      defaultNetwork.settings.dns_enabled = true;
    };

    libvirtd = {
      enable = true;
      qemu.swtpm.enable = true;
    };

    spiceUSBRedirection.enable = true;
  };

  # Use `qemu:///session` for unprivileged VMs, or authenticate via Polkit (`wheel`) for `qemu:///system`.
  programs.virt-manager.enable = true;
}
