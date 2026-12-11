# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Build Commands

```bash
# Rebuild macOS system
sudo darwin-rebuild switch --flake .#darwin

# Rebuild NixOS desktop system
sudo nixos-rebuild switch --flake .#desktop

# Check flake syntax and evaluate
nix flake check

# Build macOS system closure without switching (dry run)
nix build .#darwinConfigurations.darwin.system

# Evaluate NixOS desktop system closure (works from macOS)
nix eval .#nixosConfigurations.desktop.config.system.build.toplevel.drvPath

# Format Nix files
nix fmt

# Update all flake inputs
nix flake update

# Build custom packages
nix build .#ghidra-mcp
nix build .#ghidra-mcp-bridge
nix build .#tentrackule
```

## Architecture

This is a multi-system Nix Flakes configuration managing both macOS (`aarch64-darwin` via `nix-darwin`) and NixOS (`x86_64-linux` desktop workstation) with integrated Home Manager for user `snow`.

### Key Directories

- `flake.nix` - Multi-system flake entry point defining `darwinConfigurations.darwin`, `nixosConfigurations.desktop`, `nixosModules`, `homeModules`, overlays, custom packages, and formatter (`nixfmt-tree`) for `aarch64-darwin` and `x86_64-linux`
- `hosts/darwin/` - `nix-darwin` system configuration (Nix daemon/GC settings, macOS `system.defaults`, keyboard remapping, Touch ID sudo, SSH PQ KEX, fonts, Homebrew taps/brews/casks, and `masApps`)
- `hosts/desktop/` - NixOS workstation configuration (`default.nix` + `hardware-configuration.nix`): Niri Wayland + Noctalia v5 + SDDM Wayland, NVIDIA open driver, Intel Z390, Btrfs + swapfile/zram, Lanzaboote Secure Boot toggle (`custom.secureBoot.enable`), and Windows dual-boot helper (`reboot-to-windows`)
- `modules/nixos/` - Reusable NixOS modules:
  - Phase 1 foundation: `core.nix`, `boot.nix`, `audio.nix`, `networking.nix`, `hardware/intel-z390.nix`, `hardware/nvidia.nix`, `desktop/niri.nix`
  - Phase 2 stack: `peripherals.nix`, `gaming.nix`, `virtualisation.nix`, `dev.nix`, `remote.nix`
- `home-manager/` - Split user configurations (`common.nix` shared base, `darwin.nix` macOS-specific packages/Keychain/targets, `nixos.nix` NixOS desktop overrides) and assets (`assets/fastfetch/`, `assets/avatar.jpg`, `assets/wallpapers/`)
- `modules/home-manager/` - Reusable cross-platform Home Manager modules:
  - Terminal/CLI tools: `zsh.nix`, `neovim/`, `btop.nix`, `yazi.nix`, `fastfetch.nix`
  - GUI applications in `gui/`: `ghostty.nix` (Darwin/Linux keybindings & font sizes) and desktop packages (Ghidra + `ghidra-mcp` common, macOS-only apps guarded with `isDarwin`)
  - Desktop (Linux): `rose-pine.nix` (`darkman` astronomical day/night sync for `btop`, GTK/dconf & Noctalia), `niri/` (Niri 26.04 KDL config + declarative Noctalia v5 shell)
- `overlays/` - Nixpkgs overlays (`additions` for `pkgs/`, `modifications` pinning `ghidra` from `nixpkgs-ghidra`)
- `pkgs/` - Custom packages (`ghidra-mcp`, `ghidra-mcp-bridge`, `tentrackule`)
- `dotfiles/` - Raw config files linked via Home Manager (`fastfetch/`)

### Neovim

Neovim is configured using `mnw` (Minimal Neovim Wrapper) in `modules/home-manager/neovim/default.nix`, with Lua configuration and `lz.n` lazy-loaded plugin specs in `modules/home-manager/neovim/lua/`.
