{
  inputs,
  lib,
  config,
  ...
}:
let
  dir = ../packages;
  names = lib.attrNames (lib.filterAttrs (_: type: type == "directory") (builtins.readDir dir));
in
{
  flake.overlays.default =
    final: _prev:
    {
      tack = inputs.tack.packages.${final.stdenv.hostPlatform.system}.default;
      inherit (inputs.nix-minecraft.legacyPackages.${final.stdenv.hostPlatform.system}) fabricServers;
      inherit (inputs) packwiz-installer packwiz-installer-bootstrap vgpu-rs-dkms;
    }
    // lib.genAttrs names (name: final.callPackage (dir + "/${name}/package.nix") { });

  perSystem =
    { system, ... }:
    let
      pkgs = import inputs.nixpkgs {
        inherit system;
        overlays = [ config.flake.overlays.default ];
        config.allowUnfree = true;
      };
    in
    {
      _module.args.pkgs = pkgs;
      packages = lib.genAttrs names (name: pkgs.${name});
    };
}
