vim.g.mapleader = " "
vim.g.maplocalleader = "\\"

vim.o.termguicolors = true
require("vscode").setup({
  style = "dark",
  italic_comments = true,
  terminal_colors = true,
  color_overrides = {
    vscBack = "#1E1E1E",
    vscTabCurrent = "#1E1E1E",
    vscFront = "#CCCCCC",
  },
})
vim.cmd.colorscheme("vscode")

require("mini.basics").setup({
  options = { basic = true, extra_ui = true, win_borders = "single" },
  mappings = { basic = true, option_toggle_prefix = [[\]], windows = true, move_with_alt = true },
  autocommands = { basic = true },
})
vim.o.relativenumber = true
vim.o.scrolloff = 8
vim.o.winborder = "single"
vim.o.foldlevel = 99
vim.o.foldmethod = "expr"
vim.o.foldexpr = "v:lua.vim.treesitter.foldexpr()"

local icons = require("mini.icons")
icons.setup()
icons.mock_nvim_web_devicons()
icons.tweak_lsp_kind()

require("mini.notify").setup()
vim.notify = require("mini.notify").make_notify()
require("mini.input").setup()
require("mini.cmdline").setup()
require("mini.statusline").setup()
require("mini.tabline").setup()
require("mini.sessions").setup({ autowrite = true })

local starter = require("mini.starter")
starter.setup({
  items = {
    starter.sections.sessions(5, true),
    starter.sections.recent_files(5, false),
    starter.sections.pick(),
    starter.sections.builtin_actions(),
  },
})

require("mini.extra").setup()
require("mini.pick").setup()
vim.ui.select = MiniPick.ui_select
require("mini.files").setup({ windows = { preview = true, width_preview = 50 } })
require("snacks").setup({
  explorer = { replace_netrw = true },
  picker = {
    sources = {
      explorer = { layout = { layout = { position = "left", width = 30 } } },
    },
  },
})
require("mini.visits").setup()
require("mini.bufremove").setup()
require("mini.git").setup()
require("mini.diff").setup({ view = { style = "sign" } })

local misc = require("mini.misc")
misc.setup()
misc.setup_auto_root()
misc.setup_restore_cursor()
misc.setup_termbg_sync()

require("mini.indentscope").setup({ symbol = "│" })
require("mini.cursorword").setup()
require("mini.trailspace").setup()
local hipatterns = require("mini.hipatterns")
hipatterns.setup({
  highlighters = {
    fixme = { pattern = "%f[%w]()FIXME()%f[%W]", group = "MiniHipatternsFixme" },
    hack = { pattern = "%f[%w]()HACK()%f[%W]", group = "MiniHipatternsHack" },
    todo = { pattern = "%f[%w]()TODO()%f[%W]", group = "MiniHipatternsTodo" },
    note = { pattern = "%f[%w]()NOTE()%f[%W]", group = "MiniHipatternsNote" },
    hex_color = hipatterns.gen_highlighter.hex_color(),
  },
})

local ai = require("mini.ai")
local gen_ai = require("mini.extra").gen_ai_spec
ai.setup({
  custom_textobjects = {
    B = gen_ai.buffer(),
    D = gen_ai.diagnostic(),
    I = gen_ai.indent(),
    L = gen_ai.line(),
    N = gen_ai.number(),
    F = ai.gen_spec.treesitter({ a = "@function.outer", i = "@function.inner" }),
    c = ai.gen_spec.treesitter({ a = "@class.outer", i = "@class.inner" }),
  },
})
require("mini.surround").setup()
require("mini.pairs").setup()
require("mini.align").setup()
require("mini.operators").setup()
require("mini.splitjoin").setup()
require("mini.move").setup()
require("mini.bracketed").setup()
require("mini.jump").setup()
require("mini.jump2d").setup()

local snippets = require("mini.snippets")
snippets.setup({ snippets = { snippets.gen_loader.from_lang() } })
snippets.start_lsp_server()
require("mini.completion").setup()

local keymap = require("mini.keymap")
keymap.map_multistep("i", "<Tab>", { "minisnippets_next", "pmenu_next" })
keymap.map_multistep("i", "<S-Tab>", { "minisnippets_prev", "pmenu_prev" })
keymap.map_multistep("i", "<CR>", { "pmenu_accept", "minipairs_cr" })
keymap.map_multistep("i", "<BS>", { "minipairs_bs" })

vim.lsp.config("*", { capabilities = MiniCompletion.get_lsp_capabilities() })
vim.lsp.config("lua_ls", {
  settings = { Lua = { runtime = { version = "LuaJIT" }, diagnostics = { globals = { "vim" } } } },
})
vim.lsp.config("nixd", {
  settings = {
    nixd = {
      formatting = { command = { "nixfmt" } },
      options = {
        nixos = { expr = '(builtins.getFlake "/home/nixos/repos/ricoschouten/nix").nixosConfigurations.wsl.options' },
        home_manager = {
          expr = '(builtins.getFlake "/home/nixos/repos/ricoschouten/nix").nixosConfigurations.wsl.options.home-manager.users.type.getSubOptions []',
        },
      },
    },
  },
})
vim.lsp.enable({ "nixd", "lua_ls", "clangd", "rust_analyzer", "tombi", "bashls", "marksman" })
vim.diagnostic.config({
  severity_sort = true,
  virtual_text = { current_line = true },
  float = { border = "single" },
})
vim.api.nvim_create_autocmd("LspAttach", {
  callback = function(ev)
    local client = vim.lsp.get_client_by_id(ev.data.client_id)
    if client and client:supports_method("textDocument/inlayHint") then
      vim.lsp.inlay_hint.enable(true, { bufnr = ev.buf })
    end
  end,
})

vim.api.nvim_create_autocmd("FileType", {
  callback = function(ev)
    if pcall(vim.treesitter.start, ev.buf) then
      vim.bo[ev.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
    end
  end,
})

local clue = require("mini.clue")
clue.setup({
  window = { delay = 300, config = { width = "auto" } },
  triggers = {
    { mode = "n", keys = "<Leader>" },
    { mode = "x", keys = "<Leader>" },
    { mode = "n", keys = [[\]] },
    { mode = "n", keys = "g" },
    { mode = "x", keys = "g" },
    { mode = "n", keys = "'" },
    { mode = "n", keys = "`" },
    { mode = "n", keys = '"' },
    { mode = "x", keys = '"' },
    { mode = "i", keys = "<C-r>" },
    { mode = "c", keys = "<C-r>" },
    { mode = "n", keys = "<C-w>" },
    { mode = "n", keys = "z" },
    { mode = "x", keys = "z" },
    { mode = "n", keys = "[" },
    { mode = "n", keys = "]" },
    { mode = "i", keys = "<C-x>" },
  },
  clues = {
    { mode = "n", keys = "<Leader>b", desc = "+Buffer" },
    { mode = "n", keys = "<Leader>f", desc = "+Find" },
    { mode = "n", keys = "<Leader>g", desc = "+Git" },
    { mode = "n", keys = "<Leader>l", desc = "+LSP" },
    { mode = "n", keys = "<Leader>s", desc = "+Session" },
    { mode = "n", keys = "<Leader>v", desc = "+Visits" },
    clue.gen_clues.builtin_completion(),
    clue.gen_clues.g(),
    clue.gen_clues.marks(),
    clue.gen_clues.registers(),
    clue.gen_clues.square_brackets(),
    clue.gen_clues.windows({ submode_resize = true }),
    clue.gen_clues.z(),
  },
})

local function leader(keys, rhs, desc, mode)
  vim.keymap.set(mode or "n", "<Leader>" .. keys, rhs, { desc = desc })
end
local pickers = MiniExtra.pickers

leader("<Space>", function() MiniPick.builtin.files() end, "Find files")
leader("/", function() MiniPick.builtin.grep_live() end, "Grep")

leader("bd", function() MiniBufremove.delete() end, "Delete")
leader("bw", function() MiniBufremove.wipeout() end, "Wipeout")
leader("bt", function() MiniTrailspace.trim() end, "Trim trailing whitespace")

leader("e", function() Snacks.explorer() end, "Sidebar")
leader("E", function() MiniFiles.open(vim.api.nvim_buf_get_name(0)) end, "Explorer (file)")

leader("ff", function() MiniPick.builtin.files() end, "Files")
leader("fg", function() MiniPick.builtin.grep_live() end, "Grep live")
leader("fw", function() MiniPick.builtin.grep({ pattern = vim.fn.expand("<cword>") }) end, "Grep word")
leader("fb", function() MiniPick.builtin.buffers() end, "Buffers")
leader("fr", function() pickers.oldfiles() end, "Recent files")
leader("fh", function() MiniPick.builtin.help() end, "Help")
leader("fk", function() pickers.keymaps() end, "Keymaps")
leader("fc", function() pickers.commands() end, "Commands")
leader("fd", function() pickers.diagnostic({ scope = "current" }) end, "Diagnostics (buffer)")
leader("fD", function() pickers.diagnostic() end, "Diagnostics (all)")
leader("fl", function() pickers.buf_lines({ scope = "current" }) end, "Lines")
leader("fs", function() pickers.lsp({ scope = "document_symbol" }) end, "Symbols (buffer)")
leader("fS", function() pickers.lsp({ scope = "workspace_symbol" }) end, "Symbols (workspace)")
leader("fv", function() pickers.visit_paths() end, "Visited paths")
leader("fR", function() MiniPick.builtin.resume() end, "Resume")

leader("gd", function() MiniDiff.toggle_overlay() end, "Toggle diff overlay")
leader("gs", function() MiniGit.show_at_cursor() end, "Show at cursor", { "n", "x" })
leader("gh", function() pickers.git_hunks() end, "Hunks")
leader("gc", function() pickers.git_commits() end, "Commits")
leader("gb", function() pickers.git_branches() end, "Branches")

leader("la", vim.lsp.buf.code_action, "Code action")
leader("lf", function() vim.lsp.buf.format() end, "Format")
leader("lr", vim.lsp.buf.rename, "Rename")
leader("ld", function() pickers.lsp({ scope = "definition" }) end, "Definition")
leader("lR", function() pickers.lsp({ scope = "references" }) end, "References")
leader("li", function()
  vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled({ bufnr = 0 }), { bufnr = 0 })
end, "Toggle inlay hints")

leader("ss", function() MiniSessions.select() end, "Select")
leader("sw", function()
  vim.ui.input({ prompt = "Session name: " }, function(name)
    if name and name ~= "" then MiniSessions.write(name) end
  end)
end, "Write")
leader("sd", function() MiniSessions.select("delete") end, "Delete")

leader("vv", function() MiniVisits.add_label() end, "Add label")
leader("vV", function() MiniVisits.remove_label() end, "Remove label")
leader("vl", function() pickers.visit_labels() end, "Labels")
