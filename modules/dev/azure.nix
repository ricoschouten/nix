{
  flake.modules.darwin.base = {
    homebrew.taps = [ "azure/functions" ];
  };

  flake.modules.homeManager.darwin =
    { pkgs, ... }:
    {
      home.packages = [ pkgs.azure-storage-azcopy ];
    };
}
