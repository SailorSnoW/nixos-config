{
  config,
  lib,
  outputs,
  ...
}:
let
  esc = builtins.fromJSON ''"\u001b"'';
in
{
  programs.fastfetch = {
    enable = true;
    settings = {
      "$schema" = "https://github.com/fastfetch-cli/fastfetch/raw/dev/doc/json_schema.json";
      logo = {
        type = "kitty";
        source = "$HOME/Pictures/fastfetch_logos/logo.jpg";
        padding.top = 1;
        width = 28;
      };
      display = {
        separator = "  ";
        duration = {
          abbreviation = true;
          spaceBeforeUnit = "never";
        };
        color = "38;2;245;194;231";
        constants = [
          "${esc}[38;2;245;194;231m"
          "${esc}[38;2;235;188;186m"
          "${esc}[38;2;246;193;119m"
          "${esc}[38;2;156;207;216m"
          "${esc}[38;2;196;167;231m"
        ];
      };
      modules = [
        "break"
        {
          type = "custom";
          key = "{$5}    ⊹₊⋆☁︎⋆⁺₊ nullptr::snow .🌙⊹₊.";
        }
        {
          type = "custom";
          key = "╭───────────────────────────────────╮";
        }
        {
          type = "kernel";
          key = "│ {$2}{$1}  kernel";
          format = "{$1}{release>22}{$1} │";
        }
        {
          type = "uptime";
          key = "│ {$3}{$1}  uptime";
          format = "{$1}{formatted>22}{$1} │";
        }
        {
          type = "shell";
          key = "│ {$4}{$1}  shell ";
          format = "{$1}{pretty-name>22}{$1} │";
        }
        {
          type = "memory";
          key = "│ {$5}{$1}  mem   ";
          format = "{$1}{used>10} / {total>9}{$1} │";
        }
        {
          type = "packages";
          key = "│ {$2}{$1}  pkgs  ";
          format = "{$1}{all>22}{$1} │";
        }
        {
          type = "title";
          key = "│ {$3}{$1}  user  ";
          format = "{$1}{user-name>22}{$1} │";
        }
        {
          type = "title";
          key = "│ {$4}{$1}  hname ";
          format = "{$1}{host-name>22}{$1} │";
        }
        {
          type = "os";
          key = "│ {$5}󰻀{$1}  distro";
          format = "{$1}{pretty-name>22}{$1} │";
        }
        {
          type = "custom";
          key = "╰───────────────────────────────────╯";
        }
        "break"
      ];
    };
  };

  home = {
    file."Pictures/fastfetch_logos/logo.jpg".source = outputs.lib.constants.assets.fastfetchLogo;

    # Migrate legacy `xdg.configFile."fastfetch"` directory symlink to a real directory
    # so `programs.fastfetch.settings` can link `fastfetch/config.jsonc` inside it cleanly.
    activation.migrateFastfetchDirSymlink =
      lib.hm.dag.entryBetween [ "linkGeneration" ] [ "writeBoundary" ]
        ''
          if [ -L "${config.xdg.configHome}/fastfetch" ]; then
            run rm -f "${config.xdg.configHome}/fastfetch"
          fi
        '';
  };
}
