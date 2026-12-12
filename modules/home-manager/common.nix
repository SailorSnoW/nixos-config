{
  outputs,
  pkgs,
  ...
}:
{
  imports = [
    outputs.homeModules.zsh
    outputs.homeModules.git
    outputs.homeModules.ssh
    outputs.homeModules.neovim
    outputs.homeModules.fastfetch
    outputs.homeModules.yazi
    outputs.homeModules.btop
    outputs.homeModules.ghostty
    outputs.homeModules.reverse-engineering
  ];

  home = {
    packages = with pkgs; [
      # Dev & system CLI
      rustup
      ncdu
      sops
      age
      lazydocker
      uv

      # AI CLIs & MCP servers
      claude-code
      antigravity-cli
      mistral-vibe
      imap-draft-mcp
    ];

    sessionVariables = {
      EDITOR = "nvim";
    };

    sessionPath = [
      "$HOME/.local/bin"
      "$HOME/.cargo/bin"
    ];
  };

  # Let Home Manager install and manage itself.
  programs.home-manager.enable = true;
}
