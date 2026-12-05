# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Build Commands

```bash
# Rebuild macOS system (primary command)
sudo darwin-rebuild switch --flake .#darwin

# Check flake syntax and evaluate
nix flake check

# Build system closure without switching (dry run)
nix build .#darwinConfigurations.darwin.system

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

This is a Nix Flakes-based macOS (`aarch64-darwin`) configuration using `nix-darwin` with integrated Home Manager for user `snow`.

### Key Directories

- `flake.nix` - Flake entry point defining `darwinConfigurations.darwin`, overlays, custom packages, formatter (`nixfmt`), and `homeModules`
- `hosts/darwin/` - `nix-darwin` system configuration (Nix daemon/GC settings, macOS `system.defaults`, keyboard remapping, Touch ID sudo, SSH PQ KEX, fonts, Homebrew taps/brews/casks, and `masApps`)
- `home-manager/` - User configuration entry point (`home.nix`) and assets (`assets/fastfetch/`)
- `modules/home-manager/` - Reusable Home Manager modules:
  - Terminal/CLI tools: `zsh.nix`, `neovim/`, `btop.nix`, `yazi.nix`, `fastfetch.nix`
  - GUI applications in `gui/`: `ghostty.nix` and macOS desktop packages (including Ghidra with `ghidra-mcp`)
- `overlays/` - Nixpkgs overlays (`additions` for `pkgs/`, `modifications` pinning `ghidra` from `nixpkgs-ghidra`)
- `pkgs/` - Custom packages (`ghidra-mcp`, `ghidra-mcp-bridge`, `tentrackule`)
- `dotfiles/` - Raw config files linked via Home Manager (`fastfetch/`)

### Neovim

Neovim is configured using `mnw` (Minimal Neovim Wrapper) in `modules/home-manager/neovim/default.nix`, with Lua configuration and `lz.n` lazy-loaded plugin specs in `modules/home-manager/neovim/lua/`.
