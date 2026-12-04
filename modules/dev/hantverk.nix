{
  flake.modules.homeManager.nixos =
    { pkgs, ... }:
    {
      home.packages = [ pkgs.minecraft-server ];
    };

  perSystem =
    { pkgs, ... }:
    {
      devShells.default = pkgs.mkShell {
        packages = [ pkgs.packwiz ];
      };
    };
}
