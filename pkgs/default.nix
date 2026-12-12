pkgs: {
  tentrackule = pkgs.callPackage ./tentrackule { };
  ghidra-mcp = pkgs.callPackage ./ghidra-mcp { };
  ghidra-mcp-bridge = pkgs.callPackage ./ghidra-mcp-bridge { };
}
