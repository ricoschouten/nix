{ inputs, ... }:
{
  flake.modules.homeManager.base =
    { config, pkgs, ... }:
    {
      imports = [ inputs.agenix.homeManagerModules.default ];

      home.packages = [ inputs.agenix.packages.${pkgs.stdenv.hostPlatform.system}.default ];

      age.identityPaths = [ "${config.home.homeDirectory}/.config/age/keys.txt" ];
    };
}
