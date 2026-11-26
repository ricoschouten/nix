{
  flake.modules.nixos.wsl =
    { pkgs, config, ... }:
    {
      environment.systemPackages = [
        (pkgs.writeShellApplication {
          name = "nixos";
          runtimeInputs = [
            pkgs.nvd
            pkgs.git
          ];
          text = builtins.replaceStrings [ "@host@" ] [ config.networking.hostName ] (
            builtins.readFile ./nixos-cli.sh
          );
        })
      ];
    };
}
