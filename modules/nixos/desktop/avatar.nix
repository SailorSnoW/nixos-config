{
  config,
  lib,
  outputs,
  pkgs,
  ...
}:
let
  inherit (outputs.lib) constants;
  username = config.custom.user.name;

  # Declarative user avatar for AccountsService (SDDM, Freedesktop).
  # Updates only the Icon= line so SDDM's remembered Session= choice is preserved.
  syncAccountsServiceAvatar = pkgs.writeShellApplication {
    name = "sync-accounts-service-avatar";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.gnugrep
      pkgs.gnused
    ];
    text = ''
      install -d -m 0755 /var/lib/AccountsService/icons /var/lib/AccountsService/users
      install -m 0644 "${constants.assets.avatar}" "/var/lib/AccountsService/icons/${username}"
      user_file="/var/lib/AccountsService/users/${username}"
      if [ ! -f "$user_file" ]; then
        printf '[User]\nIcon=/var/lib/AccountsService/icons/%s\nSystemAccount=false\n' "${username}" > "$user_file"
      elif grep -q '^Icon=' "$user_file"; then
        sed -i "s|^Icon=.*|Icon=/var/lib/AccountsService/icons/${username}|" "$user_file"
      else
        printf 'Icon=/var/lib/AccountsService/icons/%s\n' "${username}" >> "$user_file"
      fi
      chmod 0644 "$user_file"
    '';
  };
in
{
  services.accounts-daemon.enable = true;

  system.activationScripts.accountsServiceAvatar.text = lib.getExe syncAccountsServiceAvatar;
}
