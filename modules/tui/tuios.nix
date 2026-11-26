{ inputs, ... }:
{
  flake.modules.homeManager.nixos =
    { pkgs, ... }:
    {
      home.packages = [ inputs.tuios.packages.${pkgs.stdenv.hostPlatform.system}.tuios ];

      xdg.configFile."tuios/config.d/10-nix.toml".source = (pkgs.formats.toml { }).generate "tuios-nix.toml" {
        appearance = {
          theme = "vscode";
          border_style = "normal";
          glyphs = "vscode";
          window_button_position = "right";
          window_button_style = "pill";
          border_focused_color = "#0078D4";
          selection.bg = "#264F78";
          scrollbar.style = "thin";
          sidebar.editor = "nvim";
          sidebar.header_case = "uppercase";
          sidebar.header_style = "rule";
          sidebar.files_style = "tree";
          dock_workspace_tab_format = " Tab {index} ";
          dock_mode_pill = "input";
          dock_mode_split_letter = false;
          dock_mode_icon_terminal = "  ";
          dock_mode_icon_window = "  ";
          dock_mode_icon_tiling = "  ";
        };
        dock.right = [
          "transfers"
          "notifications"
          "copy-help"
          "cpu"
          "ram"
          "clock"
          "session-controls"
          "buttons"
        ];
        dock.tabs = {
          style = "flat";
          show_add = true;
          active_fg = "#FFFFFF";
          active_bg = "#1E1E1E";
          inactive_fg = "#969696";
          inactive_bg = "#2D2D2D";
        };
      };

      xdg.configFile."tuios/glyphs/vscode.json".text = builtins.toJSON {
        display_name = "VS Code";
        inherits = "default";
        minimize = "─";
        maximize = "□";
        close = "✕";
        pill_left = "█";
        pill_right = "█";
      };

      xdg.configFile."tuios/themes/vscode.json".text = builtins.toJSON {
        id = "vscode";
        display_name = "VS Code Dark+";
        base = "dark_plus";

        fg = "#CCCCCC";
        bg = "#1E1E1E";
        cursor = "#808080";
        selection_bg = "#264F78";

        chrome = {
          accent = "#0078D4";
          accent_bright = "#50E6FF";
          success = "#89D185";
          warning = "#CCA700";
          error = "#F85149";
          info = "#3794FF";
          surface = "#252526";
          canvas = "#1E1E1E";
          border.unfocused = "#004578";
          dock.ground = "#1E1E1E";
          rail.ground = "#1E1E1E";
        };
      };
    };
}
