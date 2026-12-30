-- The colorscheme follows the terminal in front of the user (matugen on the g815, Flexoki on the
-- laptop), also from a remote host: at startup nvim asks that terminal for its 16 ANSI colours,
-- foreground and background, and colors/terminal.lua builds every shade from the answers. Until
-- they arrive the palette of the previous run is used. A terminal that never answers (mosh) gets
-- the same scheme on plain ANSI indices.
local M = {}

local cache = vim.fn.stdpath("state") .. "/terminal-palette.json"
local KEYS = 18

local function read_cache()
  local f = io.open(cache)
  if not f then
    return
  end
  local ok, data = pcall(vim.json.decode, f:read("*a"))
  f:close()
  if ok and type(data) == "table" and data.fg and data.bg and data["15"] then
    return data
  end
end

-- tmux (3.6 and 3.8 checked) relays these queries to the terminal it is attached to, so they
-- need no passthrough wrapping.
local function send(seq)
  if vim.api.nvim_ui_send then
    vim.api.nvim_ui_send(seq)
  else
    io.stdout:write(seq)
  end
end

local function hex(r, g, b)
  local function byte(s)
    return math.floor(tonumber(s, 16) / (16 ^ #s - 1) * 255 + 0.5)
  end
  return ("#%02x%02x%02x"):format(byte(r), byte(g), byte(b))
end

local function apply(palette)
  local same = vim.deep_equal(vim.g.terminal_palette, palette)
  if same and vim.o.termguicolors == (palette ~= nil) then
    return
  end
  vim.g.terminal_palette = palette
  vim.o.termguicolors = palette ~= nil
  if palette then
    -- Luminance of the background decides light or dark.
    local r, g, b = palette.bg:match("#(%x%x)(%x%x)(%x%x)")
    local lum = 0.299 * tonumber(r, 16) + 0.587 * tonumber(g, 16) + 0.114 * tonumber(b, 16)
    vim.o.background = lum > 140 and "light" or "dark"
  end
  if vim.g.colors_name == "terminal" then
    vim.cmd.colorscheme("terminal")
  end
end

function M.query()
  local got, count, done = {}, 0, false
  local id
  local function finish()
    if done then
      return
    end
    done = true
    pcall(vim.api.nvim_del_autocmd, id)
    if count < KEYS then
      -- Keep a palette that already answered once in this session (a slow link), else ANSI.
      if not M.answered then
        apply(nil)
      end
      return
    end
    M.answered = true
    apply(got)
    local f = io.open(cache, "w")
    if f then
      f:write(vim.json.encode(got))
      f:close()
    end
  end
  id = vim.api.nvim_create_autocmd("TermResponse", {
    callback = function(ev)
      local seq = type(ev.data) == "table" and ev.data.sequence or ""
      local key, r, g, b = seq:match("^\27%]4;(%d+);rgb:(%x+)/(%x+)/(%x+)")
      if not key then
        local which
        which, r, g, b = seq:match("^\27%]1([01]);rgb:(%x+)/(%x+)/(%x+)")
        key = which and (which == "0" and "fg" or "bg")
      end
      if key and not got[key] and (key == "fg" or key == "bg" or tonumber(key) < 16) then
        got[key] = hex(r, g, b)
        count = count + 1
        if count == KEYS then
          vim.schedule(finish)
        end
      end
    end,
  })
  for i = 0, 15 do
    send(("\27]4;%d;?\27\\"):format(i))
  end
  send("\27]10;?\27\\")
  send("\27]11;?\27\\")
  vim.defer_fn(finish, 1000)
end

function M.setup()
  local cached = read_cache()
  vim.g.terminal_palette = cached
  vim.o.termguicolors = cached ~= nil
  if #vim.api.nvim_list_uis() == 0 then
    -- Headless runs have no terminal to ask.
    vim.api.nvim_create_autocmd("UIEnter", { once = true, callback = M.query })
  else
    M.query()
  end
  -- A theme switch on the terminal's side (light and dark, a new wallpaper) reaches nvim as a
  -- change of 'background' or as a return of focus.
  vim.api.nvim_create_autocmd({ "FocusGained", "VimResume" }, { callback = M.query })
end

return M
