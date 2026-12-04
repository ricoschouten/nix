{
  flake.modules.darwin.base = {
    homebrew.casks = [
      "claude-code@latest"
      "dotnet-sdk@preview"
      "powershell@preview"
      "visual-studio-code@insiders"
    ];
  };

  flake.modules.homeManager.darwin =
    { pkgs, ... }:
    {
      home.packages = [ pkgs.openssl ];

      programs.zsh = {
        envExtra = ''
          [ -r "$HOME/.cargo/env" ] && . "$HOME/.cargo/env"
          [ -r "$HOME/.config/vite-plus/env" ] && . "$HOME/.config/vite-plus/env"
        '';

        initContent = ''
          [ -d "$HOME/.aspire/bin" ] && export PATH="$HOME/.aspire/bin:$PATH"

          export BUN_INSTALL="$HOME/.bun"
          [ -d "$BUN_INSTALL/bin" ] && export PATH="$BUN_INSTALL/bin:$PATH"
          [ -s "$BUN_INSTALL/_bun" ] && source "$BUN_INSTALL/_bun"

          [ -r "$HOME/.config/vite-plus/env" ] && . "$HOME/.config/vite-plus/env"
        '';
      };
    };
}
