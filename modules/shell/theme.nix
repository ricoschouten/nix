{
  flake.modules.homeManager.nixos = {
    programs.starship = {
      enable = true;
      enableBashIntegration = true;
      settings = {
        add_newline = true;
        palette = "azure";
        palettes.azure = {
          azure = "#0078D4";
          azure_dark = "#005A9E";
          navy = "#243A5E";
          cyan = "#50E6FF";
          neutral = "#323130";
          neutral_fg = "#A19F9D";
          ms_red = "#F25022";
          ms_green = "#7FBA00";
          ms_blue = "#00A4EF";
          ms_yellow = "#FFB900";
          white = "#FFFFFF";
        };

        format = builtins.concatStringsSep "" [
          "[](azure)"
          "[ 󰠅 ](bg:azure fg:white)"
          "$username"
          "$hostname"
          "[](fg:azure bg:azure_dark)"
          "$directory"
          "[](fg:azure_dark bg:navy)"
          "$git_branch"
          "$git_status"
          "[](fg:navy bg:neutral)"
          "$nix_shell"
          "$rust"
          "$c"
          "$cmd_duration"
          "[](fg:neutral)"
          "$line_break"
          "$character"
        ];
        right_format = "$status$time";

        username = {
          show_always = true;
          style_user = "bg:azure fg:white bold";
          style_root = "bg:azure fg:ms_yellow bold";
          format = "[$user]($style)";
        };
        hostname = {
          ssh_only = false;
          style = "bg:azure fg:white";
          format = "[@$hostname ]($style)";
        };
        directory = {
          style = "bg:azure_dark fg:white";
          read_only = " 󰌾";
          read_only_style = "bg:azure_dark fg:ms_yellow";
          format = "[ $path]($style)[$read_only]($read_only_style)[ ]($style)";
          truncation_length = 3;
          truncation_symbol = "…/";
        };
        git_branch = {
          symbol = "";
          style = "bg:navy fg:cyan";
          format = "[ $symbol $branch ]($style)";
        };
        git_status = {
          style = "bg:navy fg:ms_yellow";
          format = "[($all_status$ahead_behind )]($style)";
        };
        nix_shell = {
          symbol = "󱄅";
          style = "bg:neutral fg:ms_blue";
          format = "[ $symbol $state ]($style)";
        };
        rust = {
          symbol = "";
          style = "bg:neutral fg:ms_red";
          format = "[ $symbol $version ]($style)";
        };
        c = {
          symbol = "";
          style = "bg:neutral fg:ms_blue";
          format = "[ $symbol $version ]($style)";
        };
        cmd_duration = {
          style = "bg:neutral fg:ms_yellow";
          format = "[ 󱎫 $duration ]($style)";
        };
        status = {
          disabled = false;
          symbol = "✗";
          style = "fg:ms_red";
          format = "[$symbol $status ]($style)";
        };
        time = {
          disabled = false;
          time_format = "%H:%M";
          style = "fg:neutral_fg";
          format = "[$time]($style)";
        };
        character = {
          success_symbol = "[❯](bold cyan)";
          error_symbol = "[❯](bold ms_red)";
          vimcmd_symbol = "[❮](bold ms_green)";
        };
      };
    };

    programs.atuin = {
      settings.theme.name = "azure";
      themes.azure = {
        theme.name = "azure";
        colors = {
          AlertInfo = "#50E6FF";
          AlertWarn = "#FFB900";
          AlertError = "#F25022";
          Annotation = "#A19F9D";
          Guidance = "#0078D4";
          Important = "#00A4EF";
          Title = "#0078D4";
        };
      };
    };
  };
}
