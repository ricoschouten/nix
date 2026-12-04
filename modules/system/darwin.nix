{ inputs, config, ... }:
{
  flake.modules.darwin.base = {
    imports = [
      config.flake.modules.generic.base
      inputs.home-manager.darwinModules.home-manager
    ];

    nix.enable = false;

    system.configurationRevision = inputs.self.rev or inputs.self.dirtyRev or null;
  };
}
