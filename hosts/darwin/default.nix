{
  outputs,
  ...
}:
{
  imports = [
    outputs.darwinModules.core
    outputs.darwinModules.defaults
    outputs.darwinModules.homebrew
  ];

  system.stateVersion = 6;
}
