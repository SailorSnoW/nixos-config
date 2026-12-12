{
  config,
  lib,
  pkgs,
  ...
}:
{
  programs = {
    zsh = {
      enable = true;
      enableCompletion = true;
      autosuggestion.enable = true;
      syntaxHighlighting.enable = true;
      dotDir = "${config.xdg.configHome}/zsh";

      oh-my-zsh = {
        enable = true;
        plugins = [ "git" ];
      };

      shellAliases = {
        ff = "fastfetch";
        ls = "eza";
        lg = "lazygit";
        vi = "nvim";
      };

      history = {
        expireDuplicatesFirst = true;
        save = 1000;
      };

      initContent = lib.mkMerge [
        # Homebrew (Apple Silicon): set up PATH/MANPATH/env before compinit so
        # brew binaries and zsh completions are available.
        (lib.mkIf pkgs.stdenv.hostPlatform.isDarwin (
          lib.mkOrder 550 ''
            eval "$(/opt/homebrew/bin/brew shellenv)"
          ''
        ))
        ''
          # Append user-writable bin directories AFTER system wrappers (/run/wrappers/bin)
          # to prevent local PATH hijacking of privileged binaries like sudo/ssh.
          typeset -U path
          path+=("$HOME/.local/bin" "$HOME/.cargo/bin")

          if [[ -t 1 ]] && command -v fastfetch >/dev/null 2>&1; then
            fastfetch
          fi
        ''
      ];
    };

    starship = {
      enable = true;
      enableZshIntegration = true;
    };

    direnv = {
      enable = true;
      enableZshIntegration = true;
      nix-direnv.enable = true;
    };

    eza = {
      enable = true;
      enableZshIntegration = true;
    };

    zoxide = {
      enable = true;
      enableZshIntegration = true;
      options = [ "--cmd cd" ];
    };
  };
}
