{ inputs, ... }:
{
  imports = [ inputs.flake-parts.flakeModules.modules ];
  debug = true;
  systems = [
    "x86_64-linux"
    "aarch64-linux"
    "x86_64-darwin"
    "aarch64-darwin"
  ];
  perSystem =
    { pkgs, ... }:
    {
      formatter = pkgs.nixfmt;
    };
}
