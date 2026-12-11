{
  config,
  lib,
  ...
}:
let
  cfg = config.custom.secureBoot;
in
{
  options.custom.secureBoot.enable = lib.mkEnableOption "Lanzaboote UEFI Secure Boot";

  config = lib.mkMerge [
    {
      boot.loader.efi.canTouchEfiVariables = true;
    }

    # Phase 1a: standard systemd-boot (before enrolling Secure Boot keys)
    (lib.mkIf (!cfg.enable) {
      boot.loader.systemd-boot = {
        enable = true;
        configurationLimit = 10;
        editor = false;
      };
    })

    # Phase 1b: Lanzaboote (after `sudo sbctl create-keys` and `sudo sbctl enroll-keys --microsoft`)
    (lib.mkIf cfg.enable {
      boot.loader.systemd-boot.enable = lib.mkForce false;
      boot.lanzaboote = {
        enable = true;
        pkiBundle = "/var/lib/sbctl";
        configurationLimit = 10;
      };
    })
  ];
}
