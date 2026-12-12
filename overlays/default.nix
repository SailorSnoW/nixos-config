# This file defines overlays
{ inputs, ... }:
{
  # This one brings our custom packages from the 'pkgs' directory
  additions = final: _prev: import ../pkgs final;

  # This one contains whatever you want to overlay
  # You can change versions, add patches, set compilation flags, anything really.
  # https://nixos.wiki/wiki/Overlays
  modifications = final: prev: {
    ghidra = inputs.nixpkgs-ghidra.legacyPackages.${final.stdenv.hostPlatform.system}.ghidra;
    # Backport of https://github.com/NixOS/nixpkgs/pull/599792 (unfree; kept out of flake `packages` so `nix flake check` stays pure)
    discord-phoenix = final.callPackage ../pkgs/discord-phoenix { };
    # Fix Faugus Launcher Discord RPC on native Discord clients ($XDG_RUNTIME_DIR/discord-ipc-*)
    # and match Discord detectable apps by title when their executables list is empty.
    faugus-launcher = prev.faugus-launcher.overridePythonAttrs (old: {
      patches = (old.patches or [ ]) ++ [ ./faugus-discord-rpc.patch ];
    });
  };
}
