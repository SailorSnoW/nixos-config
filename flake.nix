{
  description = "SnoW multi-system (nix-darwin & NixOS) configuration";

  inputs = {
    # Nixpkgs
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    nixpkgs-ghidra.url = "github:nixos/nixpkgs/3ec636362e1816bc2f0888fa0fa2c69f1bc9e504";

    # Home Manager
    home-manager.url = "github:nix-community/home-manager";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";

    # nix-darwin (macOS)
    nix-darwin.url = "github:nix-darwin/nix-darwin";
    nix-darwin.inputs.nixpkgs.follows = "nixpkgs";

    # Lanzaboote (Secure Boot for NixOS)
    lanzaboote = {
      url = "github:nix-community/lanzaboote/v1.2.0";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # MNW (Neovim)
    mnw.url = "github:Gerg-L/mnw";

    # Noctalia v5 (native C++ / OpenGL ES Wayland desktop shell)
    noctalia = {
      url = "github:noctalia-dev/noctalia";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      home-manager,
      nix-darwin,
      lanzaboote,
      ...
    }@inputs:
    let
      inherit (self) outputs;
      systems = [
        "aarch64-darwin"
        "x86_64-linux"
      ];
      forAllSystems = nixpkgs.lib.genAttrs systems;
    in
    {
      # Custom packages, accessible through 'nix build', 'nix shell', etc.
      packages = forAllSystems (system: import ./pkgs nixpkgs.legacyPackages.${system});

      # Formatter for 'nix fmt'
      formatter = forAllSystems (system: nixpkgs.legacyPackages.${system}.nixfmt-tree);

      # Custom packages and modifications, exported as overlays
      overlays = import ./overlays { inherit inputs; };

      # Reusable NixOS modules
      nixosModules = import ./modules/nixos;

      # Reusable Home Manager modules
      homeModules = import ./modules/home-manager;

      # nix-darwin configuration entrypoints
      # Available through 'sudo darwin-rebuild switch --flake .#darwin'
      darwinConfigurations = {
        darwin = nix-darwin.lib.darwinSystem {
          specialArgs = { inherit inputs outputs; };
          modules = [
            ./hosts/darwin
            home-manager.darwinModules.home-manager
            {
              home-manager = {
                useUserPackages = true;
                useGlobalPkgs = true;
                backupFileExtension = ".backn";
                extraSpecialArgs = { inherit inputs outputs; };
                users.snow = import ./home-manager/darwin.nix;
              };
            }
          ];
        };
      };

      # NixOS configuration entrypoints
      # Available through 'sudo nixos-rebuild switch --flake .#desktop'
      nixosConfigurations = {
        desktop = nixpkgs.lib.nixosSystem {
          specialArgs = { inherit inputs outputs; };
          modules = [
            ./hosts/desktop
            lanzaboote.nixosModules.lanzaboote
            home-manager.nixosModules.home-manager
            {
              home-manager = {
                useUserPackages = true;
                useGlobalPkgs = true;
                backupFileExtension = ".backn";
                extraSpecialArgs = { inherit inputs outputs; };
                users.snow = import ./home-manager/nixos.nix;
              };
            }
          ];
        };
      };
    };
}
