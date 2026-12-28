# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Build Commands

```bash
# Rebuild macOS system
sudo darwin-rebuild switch --flake .#darwin

# Rebuild NixOS desktop system
sudo nixos-rebuild switch --flake .#desktop

# Check flake syntax, formatting, statix, deadnix, and evaluate
nix flake check

# Evaluate all systems (including aarch64-darwin from Linux and vice versa)
nix flake check --all-systems --no-build

# Build macOS system closure without switching (dry run)
nix build .#darwinConfigurations.darwin.system

# Build NixOS desktop system closure without switching
nix build .#nixosConfigurations.desktop.config.system.build.toplevel

# Format Nix files
nix fmt

# Enter dev shell (nixfmt-tree, statix, deadnix, nixd)
nix develop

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

- `flake.nix` — Multi-system flake entry point exporting `lib`, `packages`, `formatter` (`nixfmt-tree`), `checks` (`formatting`, `statix`, `deadnix`), `devShells`, `overlays` (`additions`, `modifications`, `default`), `nixosModules`, `darwinModules`, `homeModules`, `darwinConfigurations.darwin`, and `nixosConfigurations.desktop`
- `lib/` — Flake helpers exposed to every module as `outputs.lib`:
  - `default.nix` (`mkNixosSystem`, `mkDarwinSystem`, `forAllSystems`), `constants.nix` (`user`, `location`, `theme` incl. Rosé Pine `palettes`, `ssh`, `assets`)
  - `sandbox.nix` (`mkGuiSandbox`: Bubblewrap + filtered D-Bus wrapper for GUI apps), `noctalia.nix` (`mkNoctaliaMsg`: Noctalia IPC from outside the Wayland session)
- `assets/` — Shared static assets (`avatar.jpg`, `fastfetch/logo.jpg`, `wallpapers/anime-{dark.jpg,pastel.png}`)
- `hosts/` — Thin host entry points (system + Home Manager profiles co-located per host):
  - `hosts/darwin/` — `default.nix` (composes `darwinModules`) + `home.nix` (macOS CLI & GUI apps)
  - `hosts/desktop/` — `default.nix` (composes `nixosModules`, Lanzaboote toggle, authorized SSH keys, Windows archive mount), `hardware-configuration.nix`, and `home.nix` (desktop apps & SSH commit signing)
- `modules/common/` — System modules shared identically by both NixOS and `nix-darwin`:
  - `default.nix` (`custom.user` options, Zsh, base CLI packages), `nix.nix` (Nix settings, optimise/GC, nixpkgs `allowUnfree` & overlay), `fonts.nix` (shared font stack)
- `modules/darwin/` — Reusable `nix-darwin` modules (`core.nix`, `defaults.nix`, `homebrew.nix`)
- `modules/nixos/` — Reusable NixOS modules:
  - System & foundation: `core.nix`, `boot.nix` (self-contained Lanzaboote + Plymouth silent boot), `storage.nix` (TRIM, Btrfs scrub, ZRAM), `audio.nix`, `networking.nix` (Cloudflare DoT)
  - Security: `hardening.nix` (AppArmor, sudo, faillock, audit, sysctl, USBGuard), `sandbox.nix` (`sandbox-run` & `ai-sandbox` CLI jails)
  - Hardware: `hardware/intel.nix`, `hardware/nvidia.nix` (open driver, VA-API, conditional Umbriel VRAM profile)
  - Desktop & workloads: `desktop/avatar.nix` (AccountsService), `desktop/fonts.nix` (fontconfig), `desktop/sddm.nix` (Rosé Pine SDDM Wayland), `desktop/umbriel.nix`, `mail.nix` (Proton Mail Bridge user service), `proton-drive.nix` (unofficial Proton Drive client pinned to a release tag: on-demand `~/ProtonDrive` FUSE mount, app & tray), `peripherals.nix`, `gaming.nix`, `virtualisation.nix`, `dev.nix`, `remote.nix` (Tailscale + Tailscale-only SSH server, user lingering for the Rex server)
- `modules/home-manager/` — Cross-platform and Linux Home Manager modules:
  - `common.nix` — Shared user baseline, common packages, and default cross-platform imports
  - `cli/` — `zsh.nix` (Zsh, Starship, direnv, eza, zoxide), `git.nix` (Git, lazygit, gh), `ssh.nix`, `rex.nix` (Linux-only Rex server user service, reached from the Mac over SSH), `btop.nix`, `yazi.nix`, `fastfetch.nix` (declarative `programs.fastfetch.settings`)
  - `editors/neovim/` — `mnw` (Minimal Neovim Wrapper) with `lz.n` lazy-loaded Lua plugin specs in `lua/`
  - `apps/` — `ghostty.nix` (Darwin/Linux keybindings & font sizes), `firefox/` (policies, profile, Rosé Pine CSS), `thunderbird/` (policies, XDG profile, Rosé Pine CSS), `mozilla.nix` (helper, not a module: prefs shared by both and `readTheme`, which expands the `/* @rose-pine-palette@ */` CSS marker), `mpv.nix`, `spotify.nix` (sandboxed Spicetify), `reverse-engineering.nix` (Ghidra + `ghidra-mcp` + `ghidra-mcp-bridge`)
  - `desktop/` — `gtk.nix` (dconf fonts/cursor & `.face` avatar), `mime.nix` (default applications), `rose-pine.nix` (`darkman` astronomical day/night sync), `umbriel/` (Umbriel TOML config + declarative Noctalia v5 shell)
- `overlays/` — Nixpkgs overlays (`additions`, `modifications` pinning `ghidra`, sourcing AI CLIs from `llm-agents.nix`, backporting `discord-phoenix`, patching `faugus-launcher`, and composed `default`)
- `pkgs/` — Custom packages (`ghidra-mcp`, `ghidra-mcp-bridge`, `imap-draft-mcp`, `tentrackule`, and unfree `discord-phoenix` backport)
