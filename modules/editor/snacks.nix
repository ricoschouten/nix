{
  flake.modules.homeManager.darwin =
    { pkgs, ... }:
    {
      programs.nvf.settings.vim = {
        extraPackages = [
          pkgs.fd
          pkgs.ripgrep
          pkgs.lazygit
        ];

        utility.snacks-nvim = {
          enable = true;

          setupOpts = {
            explorer = {
              enabled = true;
              replace_netrw = true;
            };

            picker = {
              enabled = true;
              ui_select = true;
              sources = {
                explorer = {
                  layout.layout.position = "right";
                  win.list.keys = {
                    "<c-b>" = false;
                    "<c-p>" = false;
                    "<c-f>" = false;
                  };
                };
                smart.layout.preset = "vscode";
                commands.layout.preset = "vscode";
                files.hidden = true;
              };
            };

            dashboard = {
              enabled = true;
              preset.keys = [
                {
                  key = "f";
                  desc = "Find File";
                  action = ":lua Snacks.dashboard.pick('files')";
                }
                {
                  key = "n";
                  desc = "New File";
                  action = ":ene | startinsert";
                }
                {
                  key = "g";
                  desc = "Find Text";
                  action = ":lua Snacks.dashboard.pick('live_grep')";
                }
                {
                  key = "r";
                  desc = "Recent Files";
                  action = ":lua Snacks.dashboard.pick('oldfiles')";
                }
                {
                  key = "q";
                  desc = "Quit";
                  action = ":qa";
                }
              ];
              sections = [
                {
                  section = "keys";
                  gap = 1;
                  padding = 2;
                }
                {
                  section = "recent_files";
                  title = "Recent";
                  cwd = true;
                  indent = 2;
                  padding = 1;
                }
              ];
            };

            indent.enabled = true;
            scope.enabled = true;
            input.enabled = true;
            notifier.enabled = true;
            statuscolumn = {
              enabled = true;
              folds.open = true;
            };
            image.enabled = true;
            words.enabled = true;
            scroll.enabled = true;
            bigfile.enabled = true;
            quickfile.enabled = true;
          };
        };
      };
    };
}
