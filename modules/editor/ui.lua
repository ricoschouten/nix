local o = vim.o

o.shortmess = o.shortmess .. "Ic"
o.whichwrap = o.whichwrap .. ",<,>,[,]"

local ui2 = require("vim._core.ui2")
ui2.enable()

local function place_command_bar(floating)
  local win = ui2.wins.cmd
  if not vim.api.nvim_win_is_valid(win) then
    return
  end
  if not floating then
    vim.api.nvim_win_set_config(win, { relative = "laststatus", row = 1, col = 0, width = 10000, border = "none" })
    return
  end
  local width = math.min(64, o.columns - 4)
  local searching = vim.fn.getcmdtype():find("[/?]")
  vim.api.nvim_win_set_config(win, {
    relative = "editor",
    row = 1,
    col = searching and o.columns - width - 3 or math.floor((o.columns - width) / 2) - 1,
    width = width,
    border = "rounded",
  })
end
vim.api.nvim_create_autocmd("CmdlineEnter", {
  callback = function()
    place_command_bar(true)
  end,
})
vim.api.nvim_create_autocmd("CmdlineLeave", {
  callback = function()
    place_command_bar(false)
  end,
})

o.wildmode = "noselect:lastused,full"
o.wildoptions = "pum,fuzzy"
vim.api.nvim_create_autocmd("CmdlineChanged", {
  pattern = ":",
  callback = function()
    vim.fn.wildtrigger()
  end,
})
for key, step in pairs({ ["<Down>"] = "<C-n>", ["<Up>"] = "<C-p>" }) do
  vim.keymap.set("c", key, function()
    return vim.fn.pumvisible() == 1 and step or key
  end, { expr = true })
end

local function restyle()
  local function get(name)
    return vim.api.nvim_get_hl(0, { name = name, link = false })
  end
  local function set(name, value)
    vim.api.nvim_set_hl(0, name, value)
  end

  local text = get("Normal").fg
  local dim = get("Comment").fg
  local raised = get("CursorLine").bg

  set("Normal", { fg = text })
  set("NormalNC", { fg = text })
  set("NormalFloat", { fg = text })
  set("FloatBorder", { fg = dim })
  set("WinSeparator", { fg = dim })
  set("Pmenu", { fg = text })
  set("PmenuBorder", { fg = dim })
  set("PmenuSel", { link = "Visual" })
  set("StatusLine", { fg = text })
  set("StatusLineNC", { fg = dim })
  set("StatusDim", { fg = dim })
  set("TabLine", { fg = dim })
  set("TabLineSel", { fg = text, bg = raised, bold = true })
  set("TabAccent", { fg = get("DiagnosticInfo").fg, bg = raised })
  set("TabLineFill", {})
  set("CursorLineNr", { fg = text, bold = true })

  for _, severity in ipairs({ "Error", "Warn", "Info", "Hint", "Ok" }) do
    local colour = get("Diagnostic" .. severity).fg
    set("DiagnosticUnderline" .. severity, { undercurl = true, sp = colour })
    set("StatusMode" .. severity, { fg = colour, reverse = true, bold = true })
  end
end
vim.api.nvim_create_autocmd("ColorScheme", { callback = restyle })
restyle()

local modes = {
  n = { "NORMAL", "Info" },
  i = { "INSERT", "Ok" },
  v = { "VISUAL", "Warn" },
  V = { "VISUAL", "Warn" },
  ["\22"] = { "VISUAL", "Warn" },
  s = { "SELECT", "Warn" },
  S = { "SELECT", "Warn" },
  ["\19"] = { "SELECT", "Warn" },
  R = { "REPLACE", "Error" },
  c = { "COMMAND", "Hint" },
  t = { "TERMINAL", "Hint" },
}
local panels = {
  snacks_picker_list = "Explorer",
  snacks_picker_input = "Search",
  snacks_terminal = "Terminal",
  snacks_dashboard = "Welcome",
}

function _G.Statusline()
  local mode = modes[vim.fn.mode()] or modes.n
  local left = { ("%%#StatusMode%s# %s %%#StatusLine#"):format(mode[2], mode[1]) }
  local panel = panels[vim.bo.filetype]
  if panel then
    return left[1] .. "  " .. panel
  end
  local git = vim.b.minigit_summary
  if git and git.head_name then
    left[#left + 1] = "%#StatusDim#\u{e0a0} " .. git.head_name .. "%#StatusLine#"
  end
  left[#left + 1] = "%f %m"
  local diff = vim.b.minidiff_summary or {}
  for _, change in ipairs({ { "add", "+", "Ok" }, { "change", "~", "Warn" }, { "delete", "-", "Error" } }) do
    local count = diff[change[1]]
    if count and count > 0 then
      left[#left + 1] = ("%%#Diagnostic%s#%s%d%%#StatusLine#"):format(change[3], change[2], count)
    end
  end

  local right = {}
  local counts = vim.diagnostic.count(0)
  for severity, mark in pairs({ Error = "✘", Warn = "▲" }) do
    local count = counts[vim.diagnostic.severity[severity:upper()]]
    if count then
      right[#right + 1] = ("%%#Diagnostic%s#%s %d%%#StatusLine#"):format(severity, mark, count)
    end
  end
  local dimmed = {}
  for _, client in ipairs(vim.lsp.get_clients({ bufnr = 0 })) do
    dimmed[#dimmed + 1] = client.name
  end
  if vim.bo.filetype ~= "" then
    dimmed[#dimmed + 1] = vim.bo.filetype
  end
  if #dimmed > 0 then
    right[#right + 1] = "%#StatusDim#" .. table.concat(dimmed, "  ") .. "%#StatusLine#"
  end
  right[#right + 1] = "%l:%c "

  return table.concat(left, "  ") .. "%=" .. table.concat(right, "  ")
end
o.statusline = "%!v:lua.Statusline()"

vim.api.nvim_create_autocmd({ "ModeChanged", "DiagnosticChanged", "LspAttach", "LspDetach" }, {
  callback = vim.schedule_wrap(function()
    vim.cmd.redrawstatus()
  end),
})

vim.api.nvim_create_autocmd("User", {
  pattern = { "MiniGitUpdated", "MiniDiffUpdated" },
  callback = vim.schedule_wrap(function()
    vim.cmd.redrawstatus()
  end),
})

local last_editor
local function is_editor(win)
  return vim.api.nvim_win_is_valid(win)
    and vim.api.nvim_win_get_config(win).relative == ""
    and vim.bo[vim.api.nvim_win_get_buf(win)].buftype == ""
end
local function editor_window()
  if last_editor and is_editor(last_editor) then
    return last_editor
  end
  for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    if is_editor(win) then
      return win
    end
  end
end
vim.api.nvim_create_autocmd({ "WinEnter", "BufWinEnter" }, {
  callback = function()
    local win = vim.api.nvim_get_current_win()
    if is_editor(win) then
      last_editor = win
    end
  end,
})

function _G.Tabline()
  local editor = editor_window()
  local current = editor and vim.api.nvim_win_get_buf(editor)
  local tabs = {}
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    if vim.bo[buf].buflisted and vim.bo[buf].buftype == "" then
      local name = vim.fn.fnamemodify(vim.api.nvim_buf_get_name(buf), ":t")
      local icon = name ~= "" and MiniIcons.get("file", name) .. " " or ""
      name = name == "" and "Untitled" or name:gsub("%%", "%%%%")
      local active = buf == current
      tabs[#tabs + 1] = ("%s%%%d@v:lua.TablineClick@%s %s%s %%%d@v:lua.TablineClose@%s %%X"):format(
        active and "%#TabAccent#▎" or "%#TabLine# ",
        buf,
        active and "%#TabLineSel#" or "%#TabLine#",
        icon,
        name,
        buf,
        vim.bo[buf].modified and "●" or "×"
      )
    end
  end
  return table.concat(tabs) .. "%#TabLineFill#"
end
function _G.TablineClick(buf, _, button)
  if button == "m" then
    return Snacks.bufdelete(buf)
  end
  local editor = editor_window()
  if editor then
    vim.api.nvim_set_current_win(editor)
  end
  vim.api.nvim_set_current_buf(buf)
end
function _G.TablineClose(buf)
  Snacks.bufdelete(buf)
end
o.tabline = "%!v:lua.Tabline()"
vim.api.nvim_create_autocmd("BufModifiedSet", {
  callback = function()
    vim.cmd.redrawtabline()
  end,
})

vim.fn.mkdir(vim.fn.stdpath("cache"), "p")

require("mini.misc").setup_restore_cursor()

vim.api.nvim_create_autocmd("FileType", {
  pattern = { "snacks_picker_input", "snacks_input" },
  callback = function(event)
    vim.bo[event.buf].autocomplete = false
  end,
})

vim.api.nvim_create_autocmd("LspAttach", {
  callback = function(event)
    local client = assert(vim.lsp.get_client_by_id(event.data.client_id))
    if client:supports_method("textDocument/completion") then
      vim.lsp.completion.enable(true, client.id, event.buf, { autotrigger = true })
    end
  end,
})
