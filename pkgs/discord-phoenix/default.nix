# Backport of https://github.com/NixOS/nixpkgs/pull/599792 (discord-phoenix 2.0.101056).
# Remove once merged into nixos-unstable.
{
  lib,
  stdenvNoCC,
  callPackage,
  fetchurl,
  useFHSEnv ? true,
}:

let
  sources = lib.importJSON ./sources.json;
  source = sources.${stdenvNoCC.hostPlatform.system};
  platformArgs = {
    pname = "discord-phoenix";
    inherit (source) version;
    src = fetchurl {
      inherit (source) url hash;
      name = "discord-phoenix-${source.version}-${stdenvNoCC.hostPlatform.system}.distro";
    };
    passthru = { };
    meta = {
      description = "Discord's experimental native desktop client";
      homepage = "https://discord.com/";
      license = lib.licenses.unfree;
      sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
      maintainers = [ lib.maintainers._4evy ];
      platforms = builtins.attrNames sources;
      mainProgram = "discord-phoenix";
    };
  };
in
if stdenvNoCC.hostPlatform.isDarwin then
  callPackage ./darwin.nix platformArgs
else
  callPackage ./linux.nix (platformArgs // { inherit useFHSEnv; })
