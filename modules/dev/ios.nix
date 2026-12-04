{
  flake.modules.homeManager.darwin =
    { pkgs, ... }:
    {
      home.packages = [ pkgs.libimobiledevice ];
    };
}
