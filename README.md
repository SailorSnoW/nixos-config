# ❄️ Personal macOS (nix-darwin) Config

This repository contains my personal macOS configuration for Apple Silicon (`aarch64-darwin`), managed with [nix-darwin](https://github.com/nix-darwin/nix-darwin) and [Home Manager](https://github.com/nix-community/home-manager).

---

## 🚀 Usage

### 🍎 First-time setup

1. Install Nix (e.g., via Determinate Nix or the official installer) and [Homebrew](https://brew.sh/).
2. Clone the repository:

```bash
git clone https://github.com/SailorSnow/nixos-config.git
cd nixos-config
```

3. Bootstrap `nix-darwin`:

```bash
sudo nix run nix-darwin -- switch --flake .#darwin
```

### 🔄 Subsequent rebuilds

```bash
sudo darwin-rebuild switch --flake .#darwin
```

---

## 🔧 Build, Check, Update

- Evaluate / check flake:
  ```bash
  nix flake check
  ```
- Dry-build system closure without switching:
  ```bash
  nix build .#darwinConfigurations.darwin.system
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

- `flake.nix` / `flake.lock`: Flake entry point and locked inputs (`aarch64-darwin`)
- `hosts/darwin/`: macOS (`nix-darwin`) system configuration — Nix settings, system defaults, Touch ID for `sudo`, Caps Lock → Escape remapping, post-quantum SSH KEX, fonts, Homebrew casks & Mac App Store apps
- `home-manager/`: User-level Home Manager entry point (`home.nix`) and assets (`assets/fastfetch/`)
- `modules/home-manager/`: Reusable Home Manager modules
  - CLI: `zsh.nix` (Oh My Zsh + Starship), `neovim/` (via `mnw`), `btop.nix`, `yazi.nix`, `fastfetch.nix`
  - GUI (`gui/`): `ghostty.nix` (Rose Pine themes, Retina font config, split keybindings) and macOS desktop apps
- `overlays/`: Nixpkgs overlays (custom packages + pinned `ghidra`)
- `pkgs/`: Custom packages (`ghidra-mcp`, `ghidra-mcp-bridge`, `tentrackule`)
- `dotfiles/`: Raw dotfiles linked by Home Manager (`fastfetch/`)

---

## 🧩 Notable Choices

- **Shell & Terminal**: Zsh (Oh My Zsh + Starship + zoxide + eza + direnv) with Ghostty
- **Editor**: Neovim managed via [`mnw`](https://github.com/Gerg-L/mnw) with lazy-loaded Lua plugin configs (`lz.n`) and bundled LSPs/formatters/linters
- **macOS Defaults**: Declarative Dock, Finder, Trackpad, Keyboard, and developer preferences
- **Homebrew & MAS**: Managed declaratively through `nix-darwin` (`homebrew.casks`, `homebrew.masApps`, `cleanup = "zap"`)
- **Reverse Engineering**: Pinned Ghidra with `ghidra-mcp` extension and `ghidra-mcp-bridge`

---

## ❄️ Notes

This is a personal setup tuned for Apple Silicon macOS. Feel free to explore and adapt it.
