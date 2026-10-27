{
  lib,
  stdenvNoCC,
  fetchurl,
  unzip,
  ghidra,
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "ghidra-mcp";
  version = "7.0.0";

  src = fetchurl {
    url = "https://github.com/bethington/ghidra-mcp/releases/download/v${finalAttrs.version}/GhidraMCP-${finalAttrs.version}.zip";
    hash = "sha256-0TPEyGmg2fYFwclCa/XZBkdyppR8zs3g9C+7/+zx2BI=";
  };

  nativeBuildInputs = [ unzip ];

  dontUnpack = true;

  installPhase = ''
    runHook preInstall

    mkdir -p $out/lib/ghidra/Ghidra/Extensions
    unzip -d $out/lib/ghidra/Ghidra/Extensions $src
    touch $out/lib/ghidra/Ghidra/Extensions/GhidraMCP/.dbDirLock

    runHook postInstall
  '';

  meta = {
    description = "Ghidra extension exposing an HTTP server for MCP reverse engineering automation";
    homepage = "https://github.com/bethington/ghidra-mcp";
    license = lib.licenses.asl20;
    sourceProvenance = [ lib.sourceTypes.binaryBytecode ];
    platforms = ghidra.meta.platforms;
  };
})
