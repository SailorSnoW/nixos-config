{
  description = "SnoW macOS (nix-darwin) configuration";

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

    # MNW (Neovim)
    mnw.url = "github:Gerg-L/mnw";
  };

  outputs =
    {
      self,
      nixpkgs,
      home-manager,
      nix-darwin,
      ...
    }@inputs:
    let
      inherit (self) outputs;
      system = "aarch64-darwin";
      pkgs = nixpkgs.legacyPackages.${system};
    in
    {
      # Custom packages, accessible through 'nix build', 'nix shell', etc.
      packages.${system} = import ./pkgs pkgs;

      # Formatter for 'nix fmt'
      formatter.${system} = pkgs.nixfmt;

      # Custom packages and modifications, exported as overlays
      overlays = import ./overlays { inherit inputs; };

      # Reusable Home Manager modules
      homeModules = import ./modules/home-manager;

      # nix-darwin configuration entrypoints
      # Available through 'darwin-rebuild switch --flake .#darwin'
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
                users.snow = import ./home-manager/home.nix;
              };
            }
          ];
        };
      };
    };
}
