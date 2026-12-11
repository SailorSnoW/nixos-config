{
  pkgs,
  ...
}:
{
  # Run dynamically linked non-Nix binaries (Python wheels, RE targets, etc.)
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

    # Node.js / JS toolchain
    nodejs
    pnpm
  ];
}
