{
  flake.modules.homeManager.darwin =
    { lib, ... }:
    let
      inherit (lib.generators) mkLuaInline;
      word = text: "%f[%w]()${text}()%f[%W]";
    in
    {
      programs.nvf.settings.vim.mini = {
        icons.enable = true;

        pairs.enable = true;

        surround = {
          enable = true;
          setupOpts.mappings = {
            add = "gsa";
            delete = "gsd";
            replace = "gsr";
            find = "gsf";
            find_left = "gsF";
            highlight = "gsh";
            update_n_lines = "gsn";
          };
        };

        ai.enable = true;

        splitjoin.enable = true;

        bracketed.enable = true;

        diff = {
          enable = true;
          setupOpts.view = {
            style = "sign";
            signs = {
              add = "▎";
              change = "▎";
              delete = "▁";
            };
          };
        };

        git.enable = true;

        hipatterns = {
          enable = true;
          setupOpts.highlighters = {
            fixme = {
              pattern = word "FIXME";
              group = "MiniHipatternsFixme";
            };
            hack = {
              pattern = word "HACK";
              group = "MiniHipatternsHack";
            };
            todo = {
              pattern = word "TODO";
              group = "MiniHipatternsTodo";
            };
            note = {
              pattern = word "NOTE";
              group = "MiniHipatternsNote";
            };
            hex_color = mkLuaInline "require('mini.hipatterns').gen_highlighter.hex_color()";
          };
        };

        clue = {
          enable = true;
          setupOpts = {
            window.delay = 300;
            triggers =
              map
                (keys: {
                  mode = "n";
                  inherit keys;
                })
                [
                  "<Leader>"
                  "g"
                  "z"
                  "["
                  "]"
                  "<C-w>"
                  "'"
                  "\""
                ]
              ++ [
                {
                  mode = "x";
                  keys = "<Leader>";
                }
                {
                  mode = "x";
                  keys = "g";
                }
              ];
            clues = [
              (mkLuaInline "require('mini.clue').gen_clues.g()")
              (mkLuaInline "require('mini.clue').gen_clues.z()")
              (mkLuaInline "require('mini.clue').gen_clues.windows()")
              (mkLuaInline "require('mini.clue').gen_clues.marks()")
              (mkLuaInline "require('mini.clue').gen_clues.registers()")
              {
                mode = "n";
                keys = "<Leader>g";
                desc = "+Git";
              }
              {
                mode = "n";
                keys = "<Leader>l";
                desc = "+Language";
              }
              {
                mode = "n";
                keys = "<Leader>t";
                desc = "+Toggle";
              }
            ];
          };
        };

        misc.enable = true;
      };
    };
}
