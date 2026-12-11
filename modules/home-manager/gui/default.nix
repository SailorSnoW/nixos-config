{
  lib,
  pkgs,
  ...
}:
{
  imports = [
    ./ghostty.nix
  ];

  home.packages =
    with pkgs;
    [
      (ghidra.withExtensions (_: [ ghidra-mcp ]))
      ghidra-mcp-bridge
    ]
    ++ lib.optionals pkgs.stdenv.hostPlatform.isDarwin [
      discord
      iina
      ice-bar
      stats
      utm
      daisydisk
      crossover
      insomnia
      transmission_4-mac
      google-chrome
      godot
    ];
}
