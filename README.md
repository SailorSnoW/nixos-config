# ❄️ Personal Nix Config (nix-darwin & NixOS)

This repository contains my personal multi-system Nix Flakes configuration for:
- **`darwin`** (`aarch64-darwin`): Apple Silicon macOS managed with [nix-darwin](https://github.com/nix-darwin/nix-darwin) and [Home Manager](https://github.com/nix-community/home-manager)
- **`desktop`** (`x86_64-linux`): NixOS gaming & dev/RE workstation (Niri 26.04 with Noctalia v5 + SDDM Wayland, NVIDIA open kernel modules, Btrfs, [Lanzaboote](https://github.com/nix-community/lanzaboote) Secure Boot dual-boot with Windows 11) and Home Manager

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
4. Secure Boot (Phase 1b): after creating keys with `sudo sbctl create-keys`, set `custom.secureBoot.enable = true;` in `hosts/desktop/default.nix`, rebuild, verify with `sudo sbctl verify`, and enroll with `sudo sbctl enroll-keys --microsoft`.

---

## 🔧 Build, Check, Update

- Evaluate / check flake:
  ```bash
  nix flake check
  ```
- Dry-build macOS system closure without switching:
  ```bash
  nix build .#darwinConfigurations.darwin.system
  ```
- Evaluate NixOS desktop closure (from any platform):
  ```bash
  nix eval .#nixosConfigurations.desktop.config.system.build.toplevel.drvPath
  ```
- Format Nix files:
  ```bash
  nix fmt
  ```
- Update all inputs:
  ```bash
  nix flake update
  ```

---

## 📦 Repository Structure

- `flake.nix` / `flake.lock`: Multi-system flake entry point (`aarch64-darwin` + `x86_64-linux`) and locked inputs
- `hosts/darwin/`: macOS (`nix-darwin`) system configuration — Nix settings, system defaults, Touch ID for `sudo`, Caps Lock → Escape remapping, post-quantum SSH KEX, fonts, Homebrew casks & Mac App Store apps
- `hosts/desktop/`: NixOS (`desktop`) system configuration — modular Phase 1/2 imports, Lanzaboote Secure Boot toggle, Btrfs swapfile, and Windows archive mount
- `modules/nixos/`: Reusable NixOS modules (`core`, `boot`, `audio`, `networking`, `hardware/intel-z390`, `hardware/nvidia`, `desktop/niri`, plus Phase 2 modules `peripherals`, `gaming`, `virtualisation`, `dev`, `remote`)
- `home-manager/`: Split Home Manager entry points (`common.nix`, `darwin.nix`, `nixos.nix`) and assets (`assets/fastfetch/`, `assets/avatar.jpg`, `assets/wallpapers/`)
- `modules/home-manager/`: Reusable cross-platform Home Manager modules
  - CLI: `zsh.nix` (Oh My Zsh + Starship), `neovim/` (via `mnw`), `btop.nix`, `yazi.nix`, `fastfetch.nix`
  - GUI (`gui/`): `ghostty.nix` (Rose Pine themes, Darwin/Linux font sizes & keybindings) and desktop apps
  - Desktop (Linux): `rose-pine.nix` (`darkman` astronomical day/night sync for `btop`, GTK/dconf & Noctalia), `niri/` (Niri 26.04 KDL config + declarative Noctalia v5 shell)
- `overlays/`: Nixpkgs overlays (custom packages + pinned `ghidra`)
- `pkgs/`: Custom packages (`ghidra-mcp`, `ghidra-mcp-bridge`, `tentrackule`)
- `dotfiles/`: Raw dotfiles linked by Home Manager (`fastfetch/`)

---

## 🧩 Notable Choices

- **Shell & Terminal**: Zsh (Oh My Zsh + Starship + zoxide + eza + direnv) with Ghostty (Rose Pine Dawn/Moon)
- **Editor**: Neovim managed via [`mnw`](https://github.com/Gerg-L/mnw) with lazy-loaded Lua plugin configs (`lz.n`) and bundled LSPs/formatters/linters
- **NixOS Desktop**: Niri 26.04 Wayland + Noctalia v5 + SDDM Wayland (Rosé Pine theme), NVIDIA `open = true`, Linux 6.18 LTS, PipeWire + rtkit, XKB Caps Lock → Escape, Lanzaboote Secure Boot, and `reboot-to-windows` dual-boot helper
- **macOS Defaults & Homebrew**: Declarative Dock, Finder, Trackpad, Keyboard, Homebrew (`cleanup = "zap"`), and MAS apps
- **Reverse Engineering**: Pinned Ghidra with `ghidra-mcp` extension and `ghidra-mcp-bridge`
