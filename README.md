# ❄️ Personal Nix Config (nix-darwin & NixOS)

This repository contains my personal multi-system Nix Flakes configuration for:
- **`darwin`** (`aarch64-darwin`): Apple Silicon macOS managed with [nix-darwin](https://github.com/nix-darwin/nix-darwin) and [Home Manager](https://github.com/nix-community/home-manager)
- **`desktop`** (`x86_64-linux`): NixOS gaming & dev/RE workstation (Umbriel with Noctalia v5 + SDDM Wayland, NVIDIA open kernel modules, Btrfs, [Lanzaboote](https://github.com/nix-community/lanzaboote) Secure Boot dual-boot with Windows 11) and Home Manager

---

## 🚀 Usage

### 🍎 macOS (`darwin`)

1. Install Nix and [Homebrew](https://brew.sh/), then clone the repository:
   ```bash
   git clone https://github.com/SailorSnow/nixos-config.git
   cd nixos-config
   ```
2. Bootstrap `nix-darwin`:
   ```bash
   sudo nix run nix-darwin -- switch --flake .#darwin
   ```
3. Subsequent rebuilds:
   ```bash
   sudo darwin-rebuild switch --flake .#darwin
   ```

### 🐧 NixOS (`desktop`)

1. Generate the real `hosts/desktop/hardware-configuration.nix` on the machine (`nixos-generate-config --root /mnt --show-hardware-config`) and set the UUID of the Windows `E:` archive partition in `hosts/desktop/default.nix`.
2. Initial installation:
   ```bash
   sudo nixos-install --flake .#desktop
   ```
3. Subsequent rebuilds:
   ```bash
   sudo nixos-rebuild switch --flake .#desktop
   ```
4. Secure Boot: after creating keys with `sudo sbctl create-keys`, set `custom.secureBoot.enable = true;` in `hosts/desktop/default.nix`, rebuild, verify with `sudo sbctl verify`, and enroll with `sudo sbctl enroll-keys --microsoft`.

---

## 🔧 Build, Check, Update

- Run all checks (evaluation, `nixfmt`, `statix`, `deadnix`):
  ```bash
  nix flake check
  ```
- Evaluate across all systems (from any platform):
  ```bash
  nix flake check --all-systems --no-build
  ```
- Dry-build system closures without switching:
  ```bash
  nix build .#darwinConfigurations.darwin.system
  nix build .#nixosConfigurations.desktop.config.system.build.toplevel
  ```
- Format Nix files:
  ```bash
  nix fmt
  ```
- Enter dev shell (`nixfmt-tree`, `statix`, `deadnix`, `nixd`):
  ```bash
  nix develop
  ```
- Update all inputs:
  ```bash
  nix flake update
  ```

---

## 📦 Repository Structure

- `flake.nix` / `flake.lock`: Multi-system flake entry point (`aarch64-darwin` + `x86_64-linux`), checks, devShell, and locked inputs
- `lib/`: Shared host constructors (`mkNixosSystem`, `mkDarwinSystem`), centralized constants (user, location, theme, SSH KEX, assets), and the GUI sandbox & Noctalia IPC helpers
- `assets/`: Shared static assets (`avatar.jpg`, `fastfetch/logo.jpg`, `wallpapers/`)
- `hosts/`: Thin per-host entry points pairing system and Home Manager profiles:
  - `hosts/darwin/`: `default.nix` + `home.nix`
  - `hosts/desktop/`: `default.nix` + `hardware-configuration.nix` + `home.nix`
- `modules/common/`: Cross-OS system modules shared by NixOS and `nix-darwin` (`nix`, `fonts`, base packages, `custom.user` options)
- `modules/darwin/`: Reusable `nix-darwin` modules (`core`, `defaults`, `homebrew`)
- `modules/nixos/`: Reusable NixOS modules (`core`, `boot`, `hardening`, `sandbox`, `storage`, `audio`, `networking`, `hardware/{intel,nvidia}`, `desktop/{avatar,fonts,sddm,umbriel}`, `mail`, `proton-drive`, `peripherals`, `gaming`, `virtualisation`, `dev`, `remote`)
- `modules/home-manager/`: Reusable Home Manager modules:
  - `common.nix`: Shared cross-platform user baseline and common packages
  - `cli/`: `zsh` (Oh My Zsh + Starship + direnv + eza + zoxide), `git` (Git + lazygit + gh), `ssh`, `rex` (Rex server), `btop`, `yazi`, `fastfetch`
  - `editors/neovim/`: Neovim via `mnw` + `lz.n` Lua specs
  - `apps/`: `ghostty`, `firefox`, `thunderbird`, `mpv`, `spotify`, `reverse-engineering` (Ghidra + MCP)
  - `desktop/`: `gtk`, `mime`, `rose-pine` (`darkman` day/night sync), `umbriel` (Umbriel TOML + Noctalia v5)
- `overlays/`: Nixpkgs overlays (`additions`, `modifications`, composed `default`)
- `pkgs/`: Custom packages (`ghidra-mcp`, `ghidra-mcp-bridge`, `imap-draft-mcp`, `tentrackule`, `discord-phoenix`)

---

## 🧩 Notable Choices

- **Shell & Terminal**: Zsh (Oh My Zsh + Starship + zoxide + eza + direnv) with Ghostty (Rose Pine Dawn/Moon)
- **Editor**: Neovim managed via [`mnw`](https://github.com/Gerg-L/mnw) with lazy-loaded Lua plugin configs (`lz.n`) and bundled LSPs/formatters/linters
- **NixOS Desktop**: Umbriel Wayland + Noctalia v5 + SDDM Wayland (Rosé Pine theme), NVIDIA `open = true`, Linux LTS, PipeWire + rtkit, XKB Caps Lock → Escape, Lanzaboote Secure Boot, and `reboot-to-windows` dual-boot helper
- **macOS Defaults & Homebrew**: Declarative Dock, Finder, Trackpad, Keyboard, Homebrew (`cleanup = "zap"`), and MAS apps
- **Reverse Engineering**: Pinned Ghidra with `ghidra-mcp` extension and `ghidra-mcp-bridge`
