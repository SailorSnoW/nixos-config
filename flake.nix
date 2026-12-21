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
    # mistral-vibe, codex). Omit `nixpkgs.follows` so store hashes match prebuilt
    # binaries on `cache.numtide.com`.
    llm-agents.url = "github:numtide/llm-agents.nix";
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
      inherit (flakeLib) forAllSystems mkDarwinSystem mkNixosSystem;

      nixSource = nixpkgs.lib.fileset.toSource {
        root = ./.;
        fileset = nixpkgs.lib.fileset.fileFilter (file: file.hasExt "nix") ./.;
      };
    in
    {
      # Shared flake helpers and cross-system constants
      lib = flakeLib;

      # Custom packages, accessible through 'nix build', 'nix shell', etc.
      packages = forAllSystems (system: import ./pkgs nixpkgs.legacyPackages.${system});

      # Formatter for 'nix fmt'
      formatter = forAllSystems (system: nixpkgs.legacyPackages.${system}.nixfmt-tree);

      # Automated formatting and static analysis checks for 'nix flake check'
      checks = forAllSystems (
        system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
        in
        {
          formatting = pkgs.runCommand "check-nixfmt" { nativeBuildInputs = [ pkgs.nixfmt ]; } ''
            nixfmt --check ${nixSource}
            touch $out
          '';

          statix = pkgs.runCommand "check-statix" { nativeBuildInputs = [ pkgs.statix ]; } ''
            statix check ${nixSource}
            touch $out
          '';

          deadnix = pkgs.runCommand "check-deadnix" { nativeBuildInputs = [ pkgs.deadnix ]; } ''
            deadnix --fail ${nixSource}
            touch $out
          '';
        }
      );

      # Development shell for editing and checking this repository
      devShells = forAllSystems (
        system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
        in
        {
          default = pkgs.mkShellNoCC {
            packages = with pkgs; [
              nixfmt-tree
              statix
              deadnix
              nixd
            ];
          };
        }
      );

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
