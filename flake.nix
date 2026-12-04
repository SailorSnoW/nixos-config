{
  description = "SnoW NixOS configs";

  inputs = {
    # Nixpkgs
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    nixpkgs-ghidra.url = "github:nixos/nixpkgs/3ec636362e1816bc2f0888fa0fa2c69f1bc9e504";

    # Home manager
    home-manager.url = "github:nix-community/home-manager";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";

    # nix-darwin (macOS)
    nix-darwin.url = "github:nix-darwin/nix-darwin";
    nix-darwin.inputs.nixpkgs.follows = "nixpkgs";

    # Apple Silicon
    apple-silicon-support.url = "github:nix-community/nixos-apple-silicon";

    # WSL
    nixos-wsl.url = "github:nix-community/NixOS-WSL/main";
    nixos-wsl.inputs.nixpkgs.follows = "nixpkgs";

    # MNW
    mnw.url = "github:Gerg-L/mnw";

    # Stylix
    stylix = {
      url = "github:nix-community/stylix";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.nur.follows = "nur";
    };

    # NUR
    nur = {
      url = "github:nix-community/NUR";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Textfox
    textfox = {
      url = "github:adriankarlen/textfox";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    noctalia = {
      url = "github:noctalia-dev/noctalia-shell";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      home-manager,
      nix-darwin,
      nixos-wsl,
      stylix,
      nur,
      ...
    }@inputs:
    let
      inherit (self) outputs;
      systems = [
        "aarch64-linux"
        "x86_64-linux"
        "aarch64-darwin"
      ];
      # This is a function that generates an attribute by calling a function you
      # pass to it, with each system as an argument
      forAllSystems = nixpkgs.lib.genAttrs systems;
    in
    {
      # Your custom packages
      # Accessible through 'nix build', 'nix shell', etc
      packages = forAllSystems (system: import ./pkgs nixpkgs.legacyPackages.${system});

      # Your custom packages and modifications, exported as overlays
      overlays = import ./overlays { inherit inputs; };
      # Reusable nixos modules you might want to export
      # These are usually stuff you would upstream into nixpkgs
      nixosModules = import ./modules/nixos;
      # Reusable home-manager modules you might want to export
      # These are usually stuff you would upstream into home-manager
      homeModules = import ./modules/home-manager;

      # NixOS configuration entrypoints
      # Available through 'nixos-rebuild --flake .#your-hostname'
      nixosConfigurations = {
        # Asahi Linux
        asahi = nixpkgs.lib.nixosSystem {
          specialArgs = { inherit inputs outputs; };
          modules = [
            ./hosts/asahi/configuration.nix
            stylix.nixosModules.stylix
            nur.modules.nixos.default
            home-manager.nixosModules.home-manager
            {
              home-manager = {
                extraSpecialArgs = {
                  inherit inputs outputs;
                  # Desktop computer, so we need GUI stuff.
                  enableGui = true;
                  isDarwin = false;
                };
                backupFileExtension = ".backn";
              };

              home-manager.useUserPackages = true;
              home-manager.useGlobalPkgs = true;
              home-manager.users.snow = import ./home-manager/home.nix;
            }
          ];
        };

        # WSL
        wsl = nixpkgs.lib.nixosSystem {
          specialArgs = { inherit inputs outputs; };
          modules = [
            ./hosts/wsl/configuration.nix
            home-manager.nixosModules.home-manager
            nixos-wsl.nixosModules.default
            {
              home-manager = {
                extraSpecialArgs = {
                  inherit inputs outputs;
                  enableGui = false;
                  isDarwin = false;
                };
                backupFileExtension = ".backn";
              };

              home-manager.useUserPackages = true;
              home-manager.useGlobalPkgs = true;
              home-manager.users.snow = import ./home-manager/home.nix;
            }
          ];
        };
      };

      # nix-darwin configuration entrypoints
      # Available through 'darwin-rebuild switch --flake .#hostname'
      darwinConfigurations = {
        # macOS (Apple Silicon)
        darwin = nix-darwin.lib.darwinSystem {
          specialArgs = { inherit inputs outputs; };
          modules = [
            ./hosts/darwin
            home-manager.darwinModules.home-manager
            {
              home-manager = {
                extraSpecialArgs = {
                  inherit inputs outputs;
                  enableGui = true;
                  isDarwin = true;
                };
                backupFileExtension = ".backn";
              };

              home-manager.useUserPackages = true;
              home-manager.useGlobalPkgs = true;
              home-manager.users.snow = import ./home-manager/home.nix;
            }
          ];
        };
      };
    };
}
