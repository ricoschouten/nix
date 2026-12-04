{ config, ... }:
{
  flake.modules.generic.base =
    { pkgs, ... }:
    {
      nixpkgs.overlays = [ config.flake.overlays.default ];
      nixpkgs.config.allowUnfree = true;

      home-manager.useGlobalPkgs = true;
      home-manager.useUserPackages = true;
      home-manager.backupFileExtension = "hm-backup";

      environment.systemPackages = [ pkgs.tack ];
    };
}
