{
  flake.modules.homeManager.nixos =
    { pkgs, ... }:
    {
      home.packages = [
        pkgs.claude-code
        pkgs.python3
      ];
    };
}
