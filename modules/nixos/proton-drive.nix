{
  inputs,
  pkgs,
  ...
}:
{
  imports = [ inputs.proton-drive-linux.nixosModules.default ];

  # Unofficial Proton Drive client: on-demand FUSE mount at ~/ProtonDrive, GTK4 app and tray.
  # Do not harden this user unit like `mail.nix`: seccomp options imply NoNewPrivileges, which breaks
  # the setuid `fusermount3`, and a private mount namespace would hide ~/ProtonDrive from the session.
  #
  # Update: change the tag in `flake.nix`, `nix flake update proton-drive-linux`, `pdfs sync flush`,
  # switch, then log out and back in to restart the client and its tray.
  # Rollback: an older client refuses a newer database. Once `pdfs sync queue` is empty, stop
  # `proton-drive.service`, move ~/.local/state/proton-drive-linux and ~/.cache/proton-drive-linux
  # aside, switch back, then log out and back in. Move them, never delete them: `staging/` and
  # `recovery/` in the cache may hold the only copy of a file.
  services.proton-drive-linux.enable = true;

  # A switch would otherwise unmount ~/ProtonDrive under open files whenever the unit changes,
  # even for a `coreutils` or `tzdata` bump
  systemd.user.services.proton-drive.restartIfChanged = false;

  # Official Proton CLI, kept as a fallback (`proton-drive takeout run`)
  environment.systemPackages = [ pkgs.proton-drive-cli ];
}
