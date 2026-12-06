{ inputs, config, ... }:
let
  modules = config.flake.modules;
in
{
  flake.modules.darwin.mba = {
    nixpkgs.hostPlatform = "aarch64-darwin";

    networking.hostName = "mba";

    system.primaryUser = "ricoschouten";
    users.users.ricoschouten.home = "/Users/ricoschouten";

    home-manager.users.ricoschouten.imports = [
      modules.homeManager.base
      modules.homeManager.darwin
    ];

    system.stateVersion = 6;
  };

  flake.darwinConfigurations.mba = inputs.nix-darwin.lib.darwinSystem {
    modules = [
      modules.darwin.base
      modules.darwin.mba
    ];
  };

  perSystem =
    { pkgs, ... }:
    {
      checks.mba = builtins.seq config.flake.darwinConfigurations.mba.system.drvPath pkgs.emptyFile;
    };
}
