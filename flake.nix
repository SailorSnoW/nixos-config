{
  description = "SnoW multi-system (nix-darwin & NixOS) configuration";

  inputs = {
    # Nixpkgs
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    nixpkgs-ghidra.url = "github:nixos/nixpkgs/3ec636362e1816bc2f0888fa0fa2c69f1bc9e504";

    # Home Manager
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # nix-darwin (macOS)
    nix-darwin = {
      url = "github:nix-darwin/nix-darwin";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Lanzaboote (Secure Boot for NixOS)
    lanzaboote = {
      url = "github:nix-community/lanzaboote/v1.2.0";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # MNW (Neovim)
    mnw.url = "github:Gerg-L/mnw";

    # Spicetify (declarative Spotify theming & extensions)
    spicetify-nix = {
      url = "github:Gerg-L/spicetify-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Noctalia v5 (native C++ / OpenGL ES Wayland desktop shell)
    noctalia = {
      url = "github:noctalia-dev/noctalia";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Umbriel (native C++ / wlroots Wayland compositor by Noctalia)
    # Track the `cachix` branch without `nixpkgs.follows` so prebuilt binaries from
    # `noctalia.cachix.org` match store hashes without local C++/wlroots builds.
    umbriel.url = "github:noctalia-dev/umbriel/cachix";

    # Numtide llm-agents.nix (up-to-date AI coding CLIs: claude-code, antigravity-cli,
    # mistral-vibe, codex, t3code). Omit `nixpkgs.follows` so store hashes match prebuilt
    # binaries on `cache.numtide.com`.
    llm-agents.url = "github:numtide/llm-agents.nix";

    # Rex (Superlogical terminal multiplexer, prebuilt stable channel). Linux only gets the
    # server and CLI: there is no official Linux desktop client yet.
    rex = {
      url = "https://pkgs.superlogical.com/rex/nix/stable.tar.gz";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Proton Drive (unofficial client), pinned to a release tag: update it deliberately, see
    # `modules/nixos/proton-drive.nix`. Omit `nixpkgs.follows` so only a new tag recompiles it.
    proton-drive-linux.url = "github:narrrl/proton-drive-linux/v4.5.0";
  };

  outputs =
    {
      self,
      nixpkgs,
      ...
    }@inputs:
    let
      inherit (self) outputs;
      flakeLib = import ./lib { inherit inputs outputs; };
      inherit (flakeLib) mkDarwinSystem mkNixosSystem;

      # Evaluate an attribute set once per supported system with its (overlay-free) nixpkgs
      eachSystem = mkOutput: flakeLib.forAllSystems (system: mkOutput nixpkgs.legacyPackages.${system});

      nixSource = nixpkgs.lib.fileset.toSource {
        root = ./.;
        fileset = nixpkgs.lib.fileset.fileFilter (file: file.hasExt "nix") ./.;
      };
    in
    {
      # Shared flake helpers and cross-system constants
      lib = flakeLib;

      # Custom packages, accessible through 'nix build', 'nix shell', etc.
      packages = eachSystem (import ./pkgs);

      # Formatter for 'nix fmt'
      formatter = eachSystem (pkgs: pkgs.nixfmt-tree);

      # Automated formatting and static analysis checks for 'nix flake check'
      checks = eachSystem (
        pkgs:
        let
          mkCheck =
            tool: command:
            pkgs.runCommand "check-${tool.pname}" { nativeBuildInputs = [ tool ]; } ''
              ${command} ${nixSource}
              touch $out
            '';
        in
        {
          formatting = mkCheck pkgs.nixfmt "nixfmt --check";
          statix = mkCheck pkgs.statix "statix check";
          deadnix = mkCheck pkgs.deadnix "deadnix --fail";
        }
      );

      # Development shell for editing and checking this repository
      devShells = eachSystem (pkgs: {
        default = pkgs.mkShellNoCC {
          packages = with pkgs; [
            nixfmt-tree
            statix
            deadnix
            nixd
          ];
        };
      });

      # Custom packages and modifications, exported as overlays
      overlays = import ./overlays { inherit inputs; };

      # Reusable system and Home Manager modules
      nixosModules = import ./modules/nixos;
      darwinModules = import ./modules/darwin;
      homeModules = import ./modules/home-manager;

      # nix-darwin configuration entrypoints
      # Available through 'sudo darwin-rebuild switch --flake .#darwin'
      darwinConfigurations = {
        darwin = mkDarwinSystem {
          hostname = "darwin";
          system = "aarch64-darwin";
        };
      };

      # NixOS configuration entrypoints
      # Available through 'sudo nixos-rebuild switch --flake .#desktop'
      nixosConfigurations = {
        desktop = mkNixosSystem {
          hostname = "desktop";
          system = "x86_64-linux";
        };
      };
    };
}
