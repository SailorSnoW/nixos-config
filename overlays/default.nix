{ inputs }:
let
  additions = final: _prev: import ../pkgs final;

  modifications =
    final: prev:
    let
      llmAgents = inputs.llm-agents.packages.${final.stdenv.hostPlatform.system};
    in
    {
      ghidra = inputs.nixpkgs-ghidra.legacyPackages.${final.stdenv.hostPlatform.system}.ghidra;

      # Up-to-date AI coding CLIs from numtide/llm-agents.nix (prebuilt via cache.numtide.com)
      inherit (llmAgents)
        claude-code
        antigravity-cli
        mistral-vibe
        codex
        ;

      # Backport of https://github.com/NixOS/nixpkgs/pull/599792 (unfree; kept out of flake `packages` so `nix flake check` stays pure)
      discord-phoenix = final.callPackage ../pkgs/discord-phoenix { };

      # Match Discord detectable apps by title when their executables list is empty
      # (native Discord IPC socket discovery is upstream since faugus-launcher 2.6.3).
      faugus-launcher = prev.faugus-launcher.overridePythonAttrs (old: {
        patches = (old.patches or [ ]) ++ [ ./faugus-discord-rpc.patch ];
      });
    };
in
{
  inherit additions modifications;

  default = inputs.nixpkgs.lib.composeManyExtensions [
    additions
    modifications
  ];
}
