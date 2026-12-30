-- Statusline and buffer tabs, drawn from highlight groups of colors/terminal.lua so they follow
-- the terminal palette in truecolor and on ANSI indices alike.
local M = {}

local SEP_R, SEP_L = "\u{e0b0}", "\u{e0b2}"

local modes = {
  n = { "NORMAL", "Normal" },
  no = { "PENDING", "Normal" },
  i = { "INSERT", "Insert" },
  ic = { "INSERT", "Insert" },
  v = { "VISUAL", "Visual" },
  V = { "V-LINE", "Visual" },
  ["\22"] = { "V-BLOCK", "Visual" },
  s = { "SELECT", "Select" },
  S = { "S-LINE", "Select" },
  R = { "REPLACE", "Replace" },
  Rv = { "V-REPLACE", "Replace" },
  c = { "COMMAND", "Command" },
  t = { "TERMINAL", "Terminal" },
  nt = { "NTERMINAL", "Terminal" },
}

local special = {
  snacks_picker_list = "Explorer",
  snacks_picker_input = "Search",
  snacks_dashboard = "Home",
  snacks_terminal = "Terminal",
  lazy = "Plugins",
  trouble = "Trouble",
}

-- Text that did not come from this file (branch, file and server names) must not be read as
-- statusline items.
local function esc(text)
  return (tostring(text):gsub("%%", "%%%%"))
end

local function icon(category, name)
  local ok, glyph = pcall(function()
    return (require("mini.icons").get(category, name))
  end)
  return ok and glyph or ""
end

local function git(buf)
  local s = vim.b[buf].gitsigns_status_dict
  if not s or not s.head or s.head == "" then
    return ""
  end
  local out = "%#StText#  \u{e725} " .. esc(s.head)
  for _, part in ipairs({ { "added", "StAdded", "+" }, { "changed", "StChanged", "~" }, { "removed", "StRemoved", "-" } }) do
    local n = s[part[1]]
    if n and n > 0 then
      out = out .. " %#" .. part[2] .. "#" .. part[3] .. n
    end
  end
  return out
end

local function diagnostics(buf)
  local out = ""
  local counts = vim.diagnostic.count(buf)
  for _, d in ipairs({
    { vim.diagnostic.severity.ERROR, "StError", "\u{f057} " },
    { vim.diagnostic.severity.WARN, "StWarn", "\u{f071} " },
    { vim.diagnostic.severity.INFO, "StInfo", "\u{f05a} " },
    { vim.diagnostic.severity.HINT, "StHint", "\u{f0eb} " },
  }) do
    local n = counts[d[1]]
    if n and n > 0 then
      out = out .. "%#" .. d[2] .. "#" .. d[3] .. n .. " "
    end
  end
  return out
end

local function lsp(buf)
  local names = {}
  for _, client in ipairs(vim.lsp.get_clients({ bufnr = buf })) do
    names[#names + 1] = client.name
  end
  if #names == 0 then
    return ""
  end
  return "%#StLsp#\u{f013} " .. esc(table.concat(names, " ")) .. "  "
end

function M.render()
  local win = vim.g.statusline_winid or 0
  local buf = vim.api.nvim_win_get_buf(win)
  local mode = modes[vim.api.nvim_get_mode().mode] or modes[vim.api.nvim_get_mode().mode:sub(1, 1)] or modes.n
  local name = vim.api.nvim_buf_get_name(buf)
  local ft = vim.bo[buf].filetype
  local file = special[ft] or (name == "" and (ft ~= "" and ft or "empty")) or vim.fn.fnamemodify(name, ":t")
  local narrow = vim.o.columns < 90

  local left = table.concat({
    "%#StMode" .. mode[2] .. "# \u{e7c5} " .. mode[1] .. " ",
    "%#StModeSep" .. mode[2] .. "#" .. SEP_R,
    "%#StFile# " .. icon("file", file) .. " " .. esc(file) .. "%{&modified ? ' \u{f111}' : ''} ",
    "%#StFileSep#" .. SEP_R,
    git(buf),
  })
  local right = table.concat({
    diagnostics(buf),
    narrow and "" or lsp(buf),
    narrow and "" or ("%#StCwdSep#" .. SEP_L .. "%#StCwdIcon#\u{f07b} %#StCwd# " .. esc(vim.fn.fnamemodify(vim.fn.getcwd(), ":t")) .. " "),
    "%#StPosSep#" .. SEP_L .. "%#StPosIcon#\u{e612} %#StPos# %l:%c  %P ",
  })
  return left .. "%#StText#%=" .. right
end

function M.go(buf)
  vim.api.nvim_set_current_buf(buf)
end

function M.close(buf)
  Snacks.bufdelete(buf)
end

-- Width of a tree docked at the left edge, so the tabs start beside it and not above it.
local function sidebar_width()
  for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    local ft = vim.bo[vim.api.nvim_win_get_buf(win)].filetype
    if ft == "snacks_layout_box" and vim.api.nvim_win_get_config(win).relative == "" and vim.api.nvim_win_get_position(win)[2] == 0 then
      return vim.api.nvim_win_get_width(win) + 1
    end
  end
  return 0
end

function M.tabline()
  local side = sidebar_width()
  local current = vim.api.nvim_get_current_buf()
  local bufs = vim.tbl_filter(function(b)
    return vim.bo[b].buflisted and vim.api.nvim_buf_is_loaded(b)
  end, vim.api.nvim_list_bufs())
  -- Names shared by two tabs get their parent directory.
  local seen = {}
  for _, b in ipairs(bufs) do
    local tail = vim.fn.fnamemodify(vim.api.nvim_buf_get_name(b), ":t")
    seen[tail] = (seen[tail] or 0) + 1
  end
  local cells, width, at = {}, {}, 1
  for i, b in ipairs(bufs) do
    local path = vim.api.nvim_buf_get_name(b)
    local tail = path == "" and "No Name" or vim.fn.fnamemodify(path, ":t")
    local label = (seen[tail] or 0) > 1 and vim.fn.fnamemodify(path, ":h:t") .. "/" .. tail or tail
    local on = b == current
    local g = on and "TabOn" or "TabOff"
    if on then
      at = i
    end
    local mark = vim.bo[b].modified and ("%#" .. g .. "Mod#\u{f111} ") or ("%" .. b .. "@v:lua.require'config.statusline'.close@%#" .. g .. "Close#\u{f00d} %X")
    cells[i] = "%" .. b .. "@v:lua.require'config.statusline'.go@%#" .. g .. "#  " .. icon("file", tail) .. " " .. esc(label) .. "  %X" .. mark
    width[i] = vim.fn.strdisplaywidth(label) + 9
  end
  -- Keep the current tab on screen: drop tabs from the far side until the row fits.
  local first, last, total = 1, #cells, 0
  for _, w in ipairs(width) do
    total = total + w
  end
  local room = vim.o.columns - 12 - side
  while total > room and first < last do
    if at - first > last - at then
      total, first = total - width[first], first + 1
    else
      total, last = total - width[last], last - 1
    end
  end
  local out = ""
  if side > 0 then
    local title = " Explorer "
    local left = math.floor((side - #title) / 2)
    out = "%#SnacksExplorerInput#" .. (" "):rep(left) .. "%#SnacksPickerInputTitle#" .. title .. "%#SnacksExplorerInput#" .. (" "):rep(side - left - #title)
  end
  out = out .. ((first > 1) and "%#TabOff# \u{f104} " or "")
  out = out .. table.concat(cells, "", first, last) .. ((last < #cells) and "%#TabOff# \u{f105} " or "")
  local tabs = vim.fn.tabpagenr("$")
  local right = tabs > 1 and ("%#TabTitle# " .. vim.fn.tabpagenr() .. "/" .. tabs .. " ") or ""
  return out .. "%#TabLineFill#%=" .. right
end

return M
