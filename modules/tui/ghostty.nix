{
  flake.modules.darwin.base = {
    homebrew.casks = [ "font-sf-mono-nerd-font-ligaturized" ];
  };

  flake.modules.homeManager.darwin =
    { pkgs, ... }:
    {
      programs.ghostty = {
        enable = true;
        package = pkgs.ghostty-bin;
        settings = {
          font-family = "Liga SFMono Nerd Font";
          theme = "light:Terminal Basic,dark:Terminal Basic Dark";
        };
      };
    };
}
