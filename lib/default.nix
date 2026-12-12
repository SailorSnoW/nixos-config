{
  inputs,
  outputs,
}:
let
  inherit (inputs) nixpkgs nix-darwin home-manager;
  inherit (nixpkgs) lib;
  inherit (import ./sandbox.nix { inherit lib; }) mkGuiSandbox;

  systems = [
    "aarch64-darwin"
    "x86_64-linux"
  ];

  forAllSystems = lib.genAttrs systems;

  constants = {
    user = {
      name = "snow";
      description = "SnoW";
      email = "sailorsnow@pm.me";
      gitName = "SailorSnoW";
    };

    location = {
      address = "Paris, France";
      lat = 48.86;
      lng = 2.35;
    };

    theme = {
      cursor = {
        name = "BreezeX-RosePine-Linux";
        size = 24;
      };
      wallpapers = {
        lightRel = "Pictures/Wallpapers/anime/light/anime-pastel.png";
        darkRel = "Pictures/Wallpapers/anime/dark/anime-dark.jpg";
      };
    };

    ssh = {
      pqKex = "KexAlgorithms ^mlkem768x25519-sha256,sntrup761x25519-sha512";
    };

    assets = {
      avatar = ../assets/avatar.jpg;
      fastfetchLogo = ../assets/fastfetch/logo.jpg;
      wallpapers = {
        light = ../assets/wallpapers/anime-pastel.png;
        dark = ../assets/wallpapers/anime-dark.jpg;
      };
    };
  };

  mkHomeManagerConfig =
    {
      username,
      homeModule,
    }:
    {
      home-manager = {
        useUserPackages = true;
        useGlobalPkgs = true;
        backupFileExtension = "backn";
        extraSpecialArgs = { inherit inputs outputs; };
        users.${username} = homeModule;
      };
    };

  mkNixosSystem =
    {
      hostname,
      system ? "x86_64-linux",
      username ? constants.user.name,
      extraModules ? [ ],
    }:
    lib.nixosSystem {
      specialArgs = { inherit inputs outputs; };
      modules = [
        {
          nixpkgs.hostPlatform = lib.mkDefault system;
          custom.user.name = lib.mkDefault username;
        }
        ../modules/common
        ../hosts/${hostname}
        home-manager.nixosModules.home-manager
        (mkHomeManagerConfig {
          inherit username;
          homeModule = ../hosts/${hostname}/home.nix;
        })
      ]
      ++ extraModules;
    };

  mkDarwinSystem =
    {
      hostname,
      system ? "aarch64-darwin",
      username ? constants.user.name,
      extraModules ? [ ],
    }:
    nix-darwin.lib.darwinSystem {
      specialArgs = { inherit inputs outputs; };
      modules = [
        {
          nixpkgs.hostPlatform = lib.mkDefault system;
          custom.user.name = lib.mkDefault username;
        }
        ../modules/common
        ../hosts/${hostname}
        home-manager.darwinModules.home-manager
        (mkHomeManagerConfig {
          inherit username;
          homeModule = ../hosts/${hostname}/home.nix;
        })
      ]
      ++ extraModules;
    };
in
{
  inherit
    systems
    forAllSystems
    constants
    mkGuiSandbox
    mkNixosSystem
    mkDarwinSystem
    ;
}
