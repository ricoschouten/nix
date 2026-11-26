{ inputs, config, ... }:
{
  flake.modules.nixos.wsl = {
    imports = [ inputs.home-manager.nixosModules.home-manager ];

    home-manager.useGlobalPkgs = true;
    home-manager.useUserPackages = true;
    home-manager.users.nixos.imports = [ config.flake.modules.homeManager.nixos ];
  };

  flake.modules.homeManager.nixos = {
    programs.bash.enable = true;

    programs.atuin.enable = true;
    programs.atuin.enableBashIntegration = true;
    programs.atuin.settings = {
      enter_accept = true;
      sync.records = true;
    };

    home.stateVersion = "26.05";
  };
}
