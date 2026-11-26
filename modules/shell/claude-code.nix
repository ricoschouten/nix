{ inputs, ... }:
{
  flake.modules.homeManager.nixos =
    { config, pkgs, ... }:
    {
      imports = [ inputs.agenix.homeManagerModules.default ];

      home.packages = [
        pkgs.claude-code
        inputs.agenix.packages.${pkgs.stdenv.hostPlatform.system}.default
      ];

      age.identityPaths = [ "${config.home.homeDirectory}/.config/age/keys.txt" ];
      age.secrets.claude-oauth-token.file = ../../secrets/claude-oauth-token.age;

      programs.bash.initExtra = builtins.replaceStrings [ "@tokenFile@" ] [
        config.age.secrets.claude-oauth-token.path
      ] (builtins.readFile ./claude-code.sh);
    };
}
