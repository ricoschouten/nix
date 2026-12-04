{
  flake.modules.nixos.base =
    { pkgs, ... }:
    {
      programs.neovim = {
        enable = true;
        defaultEditor = true;
        viAlias = true;
        vimAlias = true;
        configure = {
          packages.default.start = [
            pkgs.vimPlugins.vscode-nvim
            pkgs.vimPlugins.mini-nvim
            pkgs.vimPlugins.snacks-nvim
            pkgs.vimPlugins.friendly-snippets
            pkgs.vimPlugins.nvim-lspconfig
            (pkgs.vimPlugins.nvim-treesitter.withPlugins (
              p: with p; [
                bash
                c
                cpp
                diff
                gitcommit
                json
                lua
                markdown
                markdown_inline
                nix
                query
                regex
                rust
                toml
                vim
                vimdoc
                yaml
              ]
            ))
          ];
          customRC = "luafile ${./neovim.lua}";
        };
      };

      environment.systemPackages = [
        pkgs.lua-language-server
        pkgs.clang-tools
        pkgs.bash-language-server
        pkgs.marksman
      ];
    };
}
