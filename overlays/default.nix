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

      # T3 Code (`t3` CLI + `desktop` output) limited to the agents installed here
      # (upstream also bundles cursor-agent, grok and opencode)
      t3code = llmAgents.t3code.override {
        providerPackages = [
          final.claude-code
          final.codex
        ];
      };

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
