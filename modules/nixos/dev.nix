{
  pkgs,
  ...
}:
{
  # Run dynamically linked non-Nix binaries (JetBrains toolchains, Python wheels, RE targets)
  programs.nix-ld.enable = true;

  environment.systemPackages = with pkgs; [
    # C/C++ & build toolchains
    gcc
    clang
    cmake
    ninja
    pkg-config
    gdb
    lldb
    python3

    # IDEs (rustup and ghidra + ghidra-mcp are provided via home-manager/common.nix)
    # Note: clion-2026.2.4.1 in the current nixpkgs lock has known CVEs; run `nix flake update nixpkgs`
    # when enabling Phase 2 to pull a patched release.
    jetbrains.clion
    jetbrains.rust-rover
  ];
}
