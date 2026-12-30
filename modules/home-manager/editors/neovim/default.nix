{
  inputs,
  lib,
  pkgs,
  ...
}:
{
  imports = [
    inputs.mnw.homeManagerModules.default
  ];

  programs.mnw = {
    enable = true;

    initLua = ''
      require('config')
      require('lz.n').load('plugins')
    '';

    plugins = {
      start = with pkgs.vimPlugins; [
        lz-n
        nvim-lspconfig
        blink-cmp
        mini-icons
      ];

      # Lazy-loaded plugins (configured via lz.n specs in lua/plugins/)
      opt = with pkgs.vimPlugins; [
        snacks-nvim
        nvim-lint
        conform-nvim
        which-key-nvim
        gitsigns-nvim
        trouble-nvim
        roslyn-nvim
        lazydev-nvim
        grug-far-nvim
        mini-pairs
        mini-statusline
        nvim-treesitter.withAllGrammars
        render-markdown-nvim
        (pkgs.neovimUtils.buildNeovimPlugin {
          luaAttr = pkgs.luajitPackages.rustaceanvim.overrideAttrs {
            doCheck = false;
            nativeCheckInputs = [ ];
          };
        })
        rose-pine
        noice-nvim
        todo-comments-nvim
      ];

      dev.config = {
        pure = lib.fileset.toSource {
          root = ./.;
          fileset = ./lua;
        };
      };
    };

    extraBinPath = with pkgs; [
      universal-ctags
      tree-sitter
      curl
      ripgrep
      fd
      tectonic
      imagemagick
      ghostscript
      mermaid-cli
      prettierd
      prettier
      shfmt
      stdenv.cc.cc

      lua-language-server
      stylua

      nixd
      nixfmt

      marksman
      yaml-language-server
      vscode-langservers-extracted
      vtsls
      vue-language-server
      terraform-ls

      # Linters
      shellcheck
      statix
      markdownlint-cli
      yamllint
    ];

    aliases = [ "vim" ];
  };
}
