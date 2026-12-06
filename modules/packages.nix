{
  inputs,
  lib,
  config,
  ...
}:
let
  dir = ../packages;
  names = lib.attrNames (lib.filterAttrs (_: type: type == "directory") (builtins.readDir dir));
  lock = lib.importJSON ../.tack/pins.lock.json;
in
{
  flake.overlays.default =
    final: _prev:
    {
      tack = inputs.tack.packages.${final.stdenv.hostPlatform.system}.default;
      inherit (inputs.nix-minecraft.legacyPackages.${final.stdenv.hostPlatform.system}) fabricServers;
      inherit (inputs) packwiz-installer packwiz-installer-bootstrap;
      celld-releases = {
        inherit (lock.celld-x86_64-linux) version;
        x86_64-linux = inputs.celld-x86_64-linux;
        aarch64-linux = inputs.celld-aarch64-linux;
        aarch64-darwin = inputs.celld-aarch64-darwin;
      };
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
