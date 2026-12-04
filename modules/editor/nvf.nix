{ inputs, ... }:
{
  flake.modules.homeManager.darwin =
    { pkgs, lib, ... }:
    {
      imports = [ inputs.nvf.homeModules.default ];

      home.sessionVariables.VISUAL = "nvim";

      programs.nvf = {
        enable = true;
        defaultEditor = true;

        settings.vim = {
          viAlias = true;
          vimAlias = true;

          lineNumberMode = "number";
          searchCase = "smart";
          undoFile.enable = true;
          clipboard = {
            enable = true;
            registers = "unnamedplus";
          };

          options = {
            cursorline = true;
            cursorlineopt = "number";
            wrap = false;
            scrolloff = 4;
            splitkeep = "screen";
            showmode = false;
            showcmd = false;
            ruler = false;
            laststatus = 3;
            showtabline = 2;
            cmdheight = 0;
            fillchars = "eob: ";
            winborder = "rounded";
            pumborder = "rounded";
            pumheight = 10;

            foldmethod = "expr";
            foldexpr = "v:lua.vim.treesitter.foldexpr()";
            foldtext = "";
            foldlevel = 99;

            expandtab = true;
            shiftwidth = 2;
            tabstop = 2;
            smartindent = true;
            confirm = true;
            updatetime = 250;

            keymodel = "startsel,stopsel";
            selectmode = "key";

            autocomplete = true;
            complete = "o,.,w,b";
            completeopt = "menuone,noselect,popup,fuzzy";
          };

          diagnostics = {
            enable = true;
            config = {
              underline = true;
              virtual_text = {
                prefix = "●";
                spacing = 2;
              };
              severity_sort = true;
            };
          };

          lsp.enable = true;
          languages.nix = {
            enable = true;
            treesitter.enable = true;
            lsp.servers = [ "nixd" ];
          };
          lsp.servers.nixd = {
            root_markers = [
              "flake.nix"
              ".git"
            ];
            settings.nixd.formatting.command = [ (lib.getExe pkgs.nixfmt) ];
          };

          luaConfigPost = builtins.readFile ./ui.lua;
        };
      };
    };
}
