{
  inputs,
  ...
}:
{
  imports = [
    inputs.rex.homeManagerModules.default
  ];

  # Personal Rex server (systemd user service `rex`), controlled from Rex for Mac through
  # `ssh://<user>@<host>`. It only listens on its Unix socket: remote access goes through the
  # Tailscale-only SSH server, and lingering keeps sessions alive after logout (both in
  # `modules/nixos/remote.nix`). A switch never restarts it, since that ends every session:
  # run `systemctl --user restart rex` to move to an updated version.
  services.rex.enable = true;
}
