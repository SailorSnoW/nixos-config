{
  inputs,
  outputs,
}:
let
  inherit (inputs) nixpkgs nix-darwin home-manager;
  inherit (nixpkgs) lib;

  constants = import ./constants.nix;

  forAllSystems = lib.genAttrs [
    "aarch64-darwin"
    "x86_64-linux"
  ];

  # Build a host from `hosts/<hostname>/{default,home}.nix` plus the shared system modules
  mkSystem =
    {
      builder,
      homeManagerModule,
    }:
    {
      hostname,
      system,
      username ? constants.user.name,
    }:
    builder {
      specialArgs = { inherit inputs outputs; };
      modules = [
        {
          nixpkgs.hostPlatform = lib.mkDefault system;
          custom.user.name = lib.mkDefault username;
        }
        ../modules/common
        ../hosts/${hostname}
        homeManagerModule
        {
          home-manager = {
            useUserPackages = true;
            useGlobalPkgs = true;
            backupFileExtension = "backn";
            extraSpecialArgs = { inherit inputs outputs; };
            users.${username} = ../hosts/${hostname}/home.nix;
          };
        }
      ];
    };
in
{
  inherit constants forAllSystems;
  inherit (import ./sandbox.nix { inherit lib; }) mkGuiSandbox;
  inherit (import ./noctalia.nix) mkNoctaliaMsg;

  mkNixosSystem = mkSystem {
    builder = lib.nixosSystem;
    homeManagerModule = home-manager.nixosModules.home-manager;
  };

  mkDarwinSystem = mkSystem {
    builder = nix-darwin.lib.darwinSystem;
    homeManagerModule = home-manager.darwinModules.home-manager;
  };
}
