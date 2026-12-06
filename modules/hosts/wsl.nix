{ inputs, config, ... }:
let
  modules = config.flake.modules;
in
{
  flake.modules.nixos.wsl =
    { pkgs, ... }:
    {
      imports = [ inputs.nixos-wsl.nixosModules.default ];

      wsl.enable = true;
      wsl.defaultUser = "nixos";

      networking.hostName = "wsl";

      systemd.tmpfiles.rules = [ "L+ /etc/nixos - - - - /home/nixos/repos/ricoschouten/nix" ];

      systemd.services.wsl-mnt-guard = {
        overrideStrategy = "asDropin";
        serviceConfig.ExecStart = [
          ""
          "${pkgs.coreutils}/bin/true"
        ];
        serviceConfig.ExecStop = [
          ""
          "-${pkgs.util-linux}/bin/mount --make-rslave /mnt/wsl"
        ];
      };

      home-manager.users.nixos.imports = [
        modules.homeManager.base
        modules.homeManager.nixos
      ];

      system.stateVersion = "26.05";
    };

  flake.nixosConfigurations.wsl = inputs.nixpkgs.lib.nixosSystem {
    system = "x86_64-linux";
    modules = [
      modules.nixos.base
      modules.nixos.wsl
      modules.nixos.celld
      modules.nixos.machien-stack
    ];
  };
}
