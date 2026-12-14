{
  config,
  inputs,
  lib,
  ...
}:
let
  cfg = config.custom.secureBoot;
in
{
  imports = [
    inputs.lanzaboote.nixosModules.lanzaboote
  ];

  options.custom.secureBoot.enable = lib.mkEnableOption "Lanzaboote UEFI Secure Boot";

  config = lib.mkMerge [
    {
      boot = {
        loader.efi.canTouchEfiVariables = true;

        # Graphical boot splash (UEFI BGRT vendor logo + spinner + NixOS watermark)
        # Press Esc during boot to toggle verbose logs; `boot.plymouth.enable` appends `splash`.
        # `UseSimpledrm=1` (integer parsed by `ply_key_file_get_ulong`) lets Plymouth render
        # immediately on `simpledrm` in initrd instead of waiting `DeviceTimeout` for stage-2
        # `nvidia-drm`, without bloating Lanzaboote UKIs with ~112 MB of NVIDIA open modules + GSP firmware.
        plymouth = {
          enable = true;
          theme = "bgrt";
          extraConfig = ''
            UseSimpledrm=1
          '';
        };

        # Silent boot: restrict console messages to errors while surfacing failing units automatically
        consoleLogLevel = 3;
        kernelParams = [
          "quiet"
          "rd.systemd.show_status=auto"
          "udev.log_level=3"
          "rd.udev.log_level=3"
          "vt.global_cursor_default=0"
        ];
      };
    }

    # Standard systemd-boot (before enrolling Secure Boot keys)
    (lib.mkIf (!cfg.enable) {
      boot.loader.systemd-boot = {
        enable = true;
        configurationLimit = 10;
        editor = false;
      };
    })

    # Lanzaboote (after `sudo sbctl create-keys` and `sudo sbctl enroll-keys --microsoft`)
    (lib.mkIf cfg.enable {
      boot = {
        loader.systemd-boot.enable = lib.mkForce false;
        lanzaboote = {
          enable = true;
          pkiBundle = "/var/lib/sbctl";
          configurationLimit = 10;
        };
      };
    })
  ];
}
