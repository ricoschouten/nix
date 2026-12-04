{ lib, ... }:
let
  mod = key: [
    "<C-${key}>"
    "<D-${key}>"
  ];
  modShift = key: [
    "<C-S-${key}>"
    "<D-S-${key}>"
  ];
  all = [
    "n"
    "i"
    "v"
  ];

  bind =
    extra: mode: keys: desc: action:
    map (key: { inherit mode key desc action; } // extra) (lib.toList keys);

  keys = bind { };
  call = bind { lua = true; };
  expr = bind {
    lua = true;
    expr = true;
  };
  remap = bind { noremap = false; };
  loud = bind { silent = false; };

  snacks = what: "function() Snacks.${what} end";
in
{
  flake.modules.homeManager.darwin.programs.nvf.settings.vim.keymaps = lib.concatLists [
    (call all (mod "s") "Save" ''
      function()
        if vim.api.nvim_buf_get_name(0) ~= "" then
          return vim.cmd.write()
        end
        vim.ui.input({ prompt = "Save as", completion = "file" }, function(name)
          if name and name ~= "" then
            vim.cmd.saveas(vim.fn.fnameescape(name))
          end
        end)
      end
    '')
    (call all (mod "p") "Quick open" (snacks "picker.smart()"))
    (call all (modShift "p" ++ [ "<F1>" ]) "Command palette" (snacks "picker.commands()"))
    (call all "<C-g>" "Go to line" ''
      function()
        vim.cmd.stopinsert()
        vim.api.nvim_feedkeys(":", "n", false)
      end
    '')
    (keys all "<C-PageDown>" "Next editor" "<Cmd>bnext<CR>")
    (keys all "<C-PageUp>" "Previous editor" "<Cmd>bprevious<CR>")
    (call all [ "<C-F4>" "<F28>" ] "Close editor" (snacks "bufdelete()"))

    (loud [ "n" "v" ] (mod "f") "Find" "/")
    (loud "i" (mod "f") "Find" "<Esc>/")
    (call all (modShift "f") "Search in files" (snacks "picker.grep()"))
    (keys "n" "<Esc>" "Clear search highlight" "<Cmd>nohlsearch<CR>")

    (call all (mod "b" ++ modShift "e") "Toggle explorer" (snacks "explorer()"))
    (call [ "n" "i" "v" "t" ] "<C-`>" "Toggle terminal" (snacks "terminal.toggle()"))

    (keys "v" (mod "c") "Copy" ''"+y'')
    (keys "v" (mod "x") "Cut" ''"+d'')
    (keys "v" (mod "v") "Paste" ''"_d"+P'')
    (keys "i" (mod "v") "Paste" "<C-r><C-o>+")
    (loud "c" (mod "v") "Paste" "<C-r>+")
    (keys [ "n" "i" ] (mod "z") "Undo" "<Cmd>undo<CR>")
    (keys [ "n" "i" ] (modShift "z" ++ [ "<C-y>" ]) "Redo" "<Cmd>redo<CR>")
    (keys "n" (mod "a") "Select all" "ggVG")
    (keys "i" (mod "a") "Select all" "<Esc>ggVG")

    (keys "n" "<M-Up>" "Move line up" "<Cmd>move .-2<CR>==")
    (keys "n" "<M-Down>" "Move line down" "<Cmd>move .+1<CR>==")
    (keys "i" "<M-Up>" "Move line up" "<Cmd>move .-2<CR>")
    (keys "i" "<M-Down>" "Move line down" "<Cmd>move .+1<CR>")
    (keys "v" "<M-Up>" "Move lines up" ":move '<-2<CR>gv=gv")
    (keys "v" "<M-Down>" "Move lines down" ":move '>+1<CR>gv=gv")
    (keys [ "n" "i" ] "<M-S-Up>" "Copy line up" "<Cmd>copy .-1<CR>")
    (keys [ "n" "i" ] "<M-S-Down>" "Copy line down" "<Cmd>copy .<CR>")
    (keys [ "n" "i" ] (modShift "k") "Delete line" "<Cmd>delete _<CR>")
    (keys "v" "<Tab>" "Indent" ">gv")
    (keys "v" "<S-Tab>" "Outdent" "<gv")

    (remap "n" (mod "/" ++ [ "<C-_>" ]) "Toggle comment" "gcc")
    (remap "v" (mod "/" ++ [ "<C-_>" ]) "Toggle comment" "gcgv")
    (keys "i" (mod "/" ++ [ "<C-_>" ]) "Toggle comment" "<Cmd>normal gcc<CR>")

    (expr "i" "<Tab>" "Accept suggestion" ''
      function()
        if vim.fn.pumvisible() == 1 then
          local selected = vim.fn.complete_info({ "selected" }).selected ~= -1
          return selected and "<C-y>" or "<C-n><C-y>"
        elseif vim.snippet.active({ direction = 1 }) then
          return "<Cmd>lua vim.snippet.jump(1)<CR>"
        end
        return "<Tab>"
      end
    '')
    (expr "i" "<CR>" "Accept suggestion" ''
      function()
        local selected = vim.fn.complete_info({ "selected" }).selected ~= -1
        if vim.fn.pumvisible() == 1 and selected then
          return "<C-y>"
        end
        return MiniPairs.cr()
      end
    '')
    (call "i" "<C-Space>" "Trigger suggest" ''
      function()
        if #vim.lsp.get_clients({ bufnr = 0, method = "textDocument/completion" }) > 0 then
          vim.lsp.completion.get()
        else
          vim.api.nvim_feedkeys(vim.keycode("<C-n>"), "n", false)
        end
      end
    '')

    (call all "<F12>" "Go to definition" (snacks "picker.lsp_definitions()"))
    (call all [ "<S-F12>" "<F24>" ] "Go to references" (snacks "picker.lsp_references()"))
    (call all "<F2>" "Rename symbol" "vim.lsp.buf.rename")
    (call all (mod ".") "Quick fix" "vim.lsp.buf.code_action")
    (call all (modShift "o") "Go to symbol" (snacks "picker.lsp_symbols()"))
    (call all [ "<M-S-f>" "<C-S-i>" ] "Format document" "function() vim.lsp.buf.format() end")
    (call all "<F8>" "Next problem" "function() vim.diagnostic.jump({ count = 1, float = true }) end")
    (call all [ "<S-F8>" "<F20>" ] "Previous problem" "function() vim.diagnostic.jump({ count = -1, float = true }) end")
    (call all (modShift "m") "Problems" (snacks "picker.diagnostics()"))
    (call [ "n" "i" ] "<F7>" "Next use of symbol" (snacks "words.jump(1, true)"))
    (call [ "n" "i" ] [ "<S-F7>" "<F19>" ] "Previous use of symbol" (snacks "words.jump(-1, true)"))

    (call all (modShift "g") "Source control" (snacks "lazygit()"))
    (call [ "n" "i" ] "<M-z>" "Toggle word wrap" (snacks ''toggle.option("wrap"):toggle()''))

    (call "n" "<leader>b" "Open editors" (snacks "picker.buffers()"))
    (call "n" "<leader>r" "Recent files" (snacks "picker.recent()"))
    (call "n" "<leader>R" "Reopen last picker" (snacks "picker.resume()"))
    (call "n" "<leader>u" "Undo history" (snacks "picker.undo()"))
    (call "n" "<leader>:" "Command history" (snacks "picker.command_history()"))
    (call "n" "<leader>n" "Notification history" (snacks "notifier.show_history()"))
    (call "n" "<leader>h" "Help" (snacks "picker.help()"))
    (call "n" "<leader>k" "Keyboard shortcuts" (snacks "picker.keymaps()"))
    (call "n" "<leader>." "Scratch pad" (snacks "scratch()"))
    (call "n" "<leader>z" "Zen mode" (snacks "zen()"))

    (call "n" "<leader>gg" "Source control" (snacks "lazygit()"))
    (call "n" "<leader>gs" "Changed files" (snacks "picker.git_status()"))
    (call "n" "<leader>gl" "History" (snacks "picker.git_log()"))
    (call "n" "<leader>gf" "History of this file" (snacks "picker.git_log_file()"))
    (call "n" "<leader>gb" "Blame this line" (snacks "git.blame_line()"))
    (call [ "n" "x" ] "<leader>go" "Open on the web" (snacks "gitbrowse()"))
    (call "n" "<leader>gd" "Show changes inline" "function() MiniDiff.toggle_overlay() end")

    (call "n" "<leader>tw" "Word wrap" (snacks ''toggle.option("wrap"):toggle()''))
    (call "n" "<leader>ts" "Spell check" (snacks ''toggle.option("spell"):toggle()''))
    (call "n" "<leader>tn" "Line numbers" (snacks "toggle.line_number():toggle()"))
    (call "n" "<leader>td" "Problems" (snacks "toggle.diagnostics():toggle()"))
    (call "n" "<leader>th" "Inlay hints" (snacks "toggle.inlay_hints():toggle()"))
    (call "n" "<leader>ti" "Indent guides" (snacks "toggle.indent():toggle()"))
    (call "n" "<leader>tm" "Dim other code" (snacks "toggle.dim():toggle()"))
    (call "n" "<leader>ta" "Smooth scrolling" (snacks "toggle.scroll():toggle()"))
  ];
}
