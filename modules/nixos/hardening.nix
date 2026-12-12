{
  config,
  lib,
  pkgs,
  ...
}:
{
  security = {
    # Mandatory Access Control
    apparmor = {
      enable = true;
      killUnconfinedConfinables = true;
    };

    # Harden sudo: restrict execution to `wheel`, short credential cache, PTY isolation
    sudo = {
      execWheelOnly = true;
      extraConfig = ''
        Defaults timestamp_timeout=2
        Defaults passwd_tries=3
        Defaults use_pty
      '';
    };

    # Local brute-force protection on login & SDDM (5 attempts -> 10 min lockout; root recovery exempt)
    pam.services.login = {
      allowNullPassword = lib.mkForce false;
      failDelay = {
        enable = true;
        delay = 4000000;
      };
      rules = {
        auth = {
          faillock_preauth = {
            order = config.security.pam.services.login.rules.auth.unix-early.order - 10;
            control = "required";
            modulePath = "${pkgs.linux-pam}/lib/security/pam_faillock.so";
            args = [
              "preauth"
              "silent"
              "deny=5"
              "fail_interval=900"
              "unlock_time=600"
            ];
          };
          faillock_authfail = {
            order = config.security.pam.services.login.rules.auth.unix.order + 10;
            control = "[default=die]";
            modulePath = "${pkgs.linux-pam}/lib/security/pam_faillock.so";
            args = [
              "authfail"
              "deny=5"
              "fail_interval=900"
              "unlock_time=600"
            ];
          };
        };
        account.faillock = {
          order = config.security.pam.services.login.rules.account.unix.order - 10;
          control = "required";
          modulePath = "${pkgs.linux-pam}/lib/security/pam_faillock.so";
        };
      };
    };

    # Kernel audit trail for security-critical files
    auditd.enable = true;
    audit = {
      enable = true;
      rules = [
        "-w /var/lib/sbctl -p wa -k sbctl_keys"
        "-w /etc/ssh/sshd_config -p wa -k sshd_config"
        "-w /etc/sudoers -p wa -k sudoers"
      ];
    };
  };

  # Disable core dumps to avoid leaking in-memory secrets to disk & harden tailscaled
  systemd = {
    coredump.enable = false;

    services.tailscaled.serviceConfig = {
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
  };

  # RAM-backed /tmp wiped on reboot (50% cap is allocated only on demand)
  boot = {
    tmp = {
      useTmpfs = true;
      tmpfsSize = "50%";
      cleanOnBoot = true;
    };

    # Explicitly disable systemd-boot kernel cmdline editor under Lanzaboote
    lanzaboote.settings.editor = lib.mkIf config.custom.secureBoot.enable false;

    # Memory & allocator hardening (compatible with out-of-tree NVIDIA open kernel modules;
    # `lockdown=integrity` is intentionally omitted until out-of-tree modules are signed)
    kernelParams = [
      "slab_nomerge"
      "init_on_alloc=1"
      "init_on_free=1"
      "page_alloc.shuffle=1"
      "randomize_kstack_offset=on"
      "vsyscall=none"
    ];

    # Blacklist legacy/unused network protocols, buses, and filesystems
    blacklistedKernelModules = [
      "dccp"
      "sctp"
      "rds"
      "tipc"
      "n-hdlc"
      "ax25"
      "netrom"
      "x25"
      "rose"
      "decnet"
      "econet"
      "af_802154"
      "ipx"
      "appletalk"
      "psnap"
      "p8023"
      "p8022"
      "can"
      "atm"
      "cramfs"
      "freevxfs"
      "jffs2"
      "hfs"
      "hfsplus"
      "udf"
      "firewire-core"
      "thunderbolt"
    ];

    kernel.sysctl = {
      # Kernel & memory hardening
      "kernel.kptr_restrict" = 2;
      "kernel.dmesg_restrict" = 1;
      "kernel.kexec_load_disabled" = 1;
      "kernel.unprivileged_bpf_disabled" = 2;
      "net.core.bpf_jit_harden" = 2;
      "kernel.perf_event_paranoid" = 3;
      "kernel.sysrq" = 16; # Sync-only emergency SysRq
      "kernel.yama.ptrace_scope" = 1; # Restrict ptrace to descendants (keeps gdb/lldb usable)
      "fs.suid_dumpable" = 0;
      "fs.protected_fifos" = 2;
      "fs.protected_regular" = 2;
      "fs.protected_hardlinks" = 1;
      "fs.protected_symlinks" = 1;

      # Network stack hardening (IPv4 & IPv6)
      "net.ipv4.ip_forward" = 0;
      "net.ipv4.conf.all.accept_redirects" = 0;
      "net.ipv4.conf.default.accept_redirects" = 0;
      "net.ipv4.conf.all.secure_redirects" = 0;
      "net.ipv4.conf.default.secure_redirects" = 0;
      "net.ipv4.conf.all.send_redirects" = 0;
      "net.ipv4.conf.default.send_redirects" = 0;
      "net.ipv4.conf.all.accept_source_route" = 0;
      "net.ipv4.conf.default.accept_source_route" = 0;
      "net.ipv4.conf.all.log_martians" = 1;
      "net.ipv4.conf.default.log_martians" = 1;
      "net.ipv4.icmp_echo_ignore_broadcasts" = 1;
      "net.ipv4.icmp_ignore_bogus_error_responses" = 1;
      "net.ipv4.tcp_syncookies" = 1;
      "net.ipv4.tcp_rfc1337" = 1;
      "net.ipv6.conf.all.accept_redirects" = 0;
      "net.ipv6.conf.default.accept_redirects" = 0;
      "net.ipv6.conf.all.accept_source_route" = 0;
      "net.ipv6.conf.default.accept_source_route" = 0;
      "net.ipv6.conf.all.use_tempaddr" = 2;
    };
  };

  # Block unknown hot-plugged USB devices (BadUSB / rogue HID) while allowing known peripherals
  services.usbguard = {
    enable = true;
    dbus.enable = true;
    presentControllerPolicy = "allow";
    presentDevicePolicy = "allow";
    insertedDevicePolicy = "apply-policy";
    implicitPolicyTarget = "block";
    IPCAllowedUsers = [ "root" ];
    IPCAllowedGroups = [ "wheel" ];
    rules = ''
      # Allow USB hubs
      allow with-interface equals { 09:00:* }
      # Known workstation peripherals
      allow id 3233:6301 # Ducky One2 Mini RGB
      allow id 046d:c54d # Logitech LIGHTSPEED USB Receiver
      allow id 1235:8218 # Focusrite Scarlett Solo 4th Gen
      allow id 8087:0032 # Intel AX210 Bluetooth
      allow id 054c:0ce6 # Sony DualSense Controller
      allow id 054c:0df2 # Sony DualSense Edge Controller
    '';
  };

  environment.systemPackages = [ pkgs.usbguard-notifier ];
}
