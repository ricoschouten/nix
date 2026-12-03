{
  flake.modules.homeManager.base =
    { config, pkgs, ... }:
    {
      age.secrets.git-signing-key = {
        file = ../../secrets/git-signing-key.age;
        path = "${config.home.homeDirectory}/.ssh/git-signing-key";
      };

      programs.git = {
        enable = true;
        signing = {
          format = "ssh";
          key = config.age.secrets.git-signing-key.path;
          signByDefault = true;
        };
        settings = {
          user = {
            name = "Rico Schouten";
            email = "ricoschouten@gmail.com";
          };
          init.defaultBranch = "main";
          gpg.ssh.allowedSignersFile = "${pkgs.writeText "allowed-signers" "ricoschouten@gmail.com ${builtins.readFile ../../secrets/git-signing-key.pub}"}";
        };
      };

      programs.gh = {
        enable = true;
        gitCredentialHelper.enable = true;
        settings = {
          git_protocol = "https";
          editor = "nvim";
          aliases.co = "pr checkout";
        };
      };
    };

  flake.modules.homeManager.nixos = {
    programs.lazygit = {
      enable = true;
      enableBashIntegration = true;
      settings = {
        os.editPreset = "nvim";
        gui = {
          nerdFontsVersion = "3";
          border = "single";
          theme = {
            activeBorderColor = [
              "#0078D4"
              "bold"
            ];
            inactiveBorderColor = [ "#3C3C3C" ];
            searchingActiveBorderColor = [
              "#50E6FF"
              "bold"
            ];
            optionsTextColor = [ "#0078D4" ];
            selectedLineBgColor = [ "#264F78" ];
            inactiveViewSelectedLineBgColor = [ "#37373D" ];
            cherryPickedCommitFgColor = [ "#1E1E1E" ];
            cherryPickedCommitBgColor = [ "#50E6FF" ];
            unstagedChangesColor = [ "#F14C4C" ];
            defaultFgColor = [ "#CCCCCC" ];
          };
        };
      };
    };
  };
}
