{
  config,
  outputs,
  pkgs,
  ...
}:
let
  username = config.custom.user.name;
in
{
  nix.gc.interval = {
    Weekday = 0;
    Hour = 2;
    Minute = 0;
  };

  system = {
    primaryUser = username;

    keyboard = {
      enableKeyMapping = true;
      remapCapsLockToEscape = true;
    };
  };

  users.users.${username} = {
    name = username;
    home = "/Users/${username}";
  };

  security.pam.services.sudo_local.touchIdAuth = true;

  environment = {
    # SSH: post-quantum key exchange first. Apple's /etc/ssh/crypto.conf puts the
    # classical ecdh-sha2-nistp256 first, so servers that offer it never get
    # ML-KEM. ssh keeps the first value it reads, and this file sorts before
    # 100-macos.conf, which includes that policy.
    etc."ssh/ssh_config.d/050-pq-kex.conf".text = ''
      ${outputs.lib.constants.ssh.pqKex}
    '';

    systemPackages = with pkgs; [
      coreutils
      gnused
      gawk
      gnugrep
      findutils
      tmux
      yq
      # Replaces the nodejs.org pkg in /usr/local/bin (OpenSSL 3.5.5).
      nodejs
    ];
  };
}
