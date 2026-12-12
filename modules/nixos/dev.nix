{
  pkgs,
  ...
}:
{
  # Keep `programs.nix-ld` disabled globally so generic dynamically-linked Linux ELF
  # binaries/malware cannot run directly on the host (use `nix develop`, `steam-run`,
  # Podman, or an isolated VM for non-Nix/RE targets).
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
