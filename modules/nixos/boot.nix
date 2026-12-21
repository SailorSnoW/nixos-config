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
        loader = {
          efi.canTouchEfiVariables = true;
          # Use the highest UEFI GOP console mode (also inherited by Lanzaboote's `loader.conf`)
          # so AMI/MSI UEFI does not drop to 800x600/1024x768 in the boot menu and SimpleDRM
          # stays aligned with the native-resolution UEFI BGRT logo.
          systemd-boot.consoleMode = "max";
        };

        # Graphical boot splash (UEFI BGRT vendor logo + spinner + NixOS watermark)
        # Press Esc during boot to toggle verbose logs; `boot.plymouth.enable` appends `splash`.
        # `UseSimpledrm=2` (integer parsed by `ply_key_file_get_ulong`) enables SimpleDRM in initrd
        # and sets the force flag (`0x20`) to bypass `drm.so`'s `check_simpledrm_resolution()`
        # filter (which skips 640x480/800x600/1024x768 GOP modes under `UseSimpledrm=1`), without
        # bloating Lanzaboote UKIs with ~112 MB of NVIDIA open modules + GSP firmware.
        plymouth = {
          enable = true;
          theme = "bgrt";
          extraConfig = ''
            UseSimpledrm=2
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
          settings.editor = false; # No kernel cmdline editing from the boot menu
        };
      };
    })
  ];
}
