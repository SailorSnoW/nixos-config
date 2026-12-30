{
  outputs,
  pkgs,
  ...
}:
let
  inherit (outputs.lib.constants.user) email;
in
{
  imports = [
    outputs.homeModules.common
    outputs.homeModules.rex
    outputs.homeModules.discord
    outputs.homeModules.firefox
    outputs.homeModules.mpv
    outputs.homeModules.spotify
    outputs.homeModules.thunderbird
    outputs.homeModules.gtk
    outputs.homeModules.mime
    outputs.homeModules.rose-pine
    outputs.homeModules.umbriel
  ];

  # Sign Git commits with this machine's Ed25519 SSH key (verified on GitHub & locally)
  programs.git.signing = {
    format = "ssh";
    key = "~/.ssh/id_ed25519.pub";
    signByDefault = true;
    allowedSigners = ''
      ${email} namespaces="git" ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIBzJGgyR4VqQLnDEdE70+6M0zmjDk/0exnWSh76HehYY
      ${email} namespaces="git" ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIACSnmC8Fw+zwhuRzilAaQm0qXuQ0t78GoawL3JzU2mo
    '';
  };

  home = {
    packages = with pkgs; [
      # Desktop apps
      t3code # `t3` CLI
      t3code.desktop

      # System CLI helpers
      libsecret
    ];

    # https://nixos.wiki/wiki/FAQ/When_do_I_update_stateVersion
    stateVersion = "27.05";
  };
}
