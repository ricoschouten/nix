{
  flake.modules.homeManager.base = {
    home.stateVersion = "26.05";
  };

  flake.modules.homeManager.nixos = {
    programs.bash.enable = true;

    programs.atuin.enable = true;
    programs.atuin.enableBashIntegration = true;
    programs.atuin.settings = {
      enter_accept = true;
      sync.records = true;
    };
  };

  flake.modules.homeManager.darwin = {
    programs.zsh.enable = true;
  };
}
