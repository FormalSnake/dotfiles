vim.g.lazyvim_check_order = false
vim.g.snacks_animate = false
vim.g.loaded_node_provider = 0
vim.g.loaded_perl_provider = 0
vim.g.loaded_ruby_provider = 0
vim.g.loaded_python3_provider = 0

local term = require("config.term")
term.setup()

local o = vim.opt
o.clipboard = "unnamedplus"
o.winborder = "rounded"
o.pumheight = 12
o.scrolloff = 6
o.cursorlineopt = "number"
o.swapfile = false
o.fillchars = { eob = " ", fold = " ", foldopen = "\u{f078}", foldclose = "\u{f054}", foldsep = " ", diff = "╱" }
o.listchars = { tab = "  ", trail = "·", nbsp = "␣" }
o.laststatus = 3
o.showtabline = 0
o.statusline = "%!v:lua.require'config.statusline'.render()"

vim.filetype.add({
  extension = { star = "starlark" },
  pattern = {
    [".*/docker%-compose[^/]*%.ya?ml"] = "yaml.docker-compose",
    [".*/compose[^/]*%.ya?ml"] = "yaml.docker-compose",
    [".*/ghostty/config"] = "ghostty",
    [".*/ghostty/platform"] = "ghostty",
  },
})

-- Over ssh there is no wl-copy or pbcopy that reaches the screen in front of the user. Inside
-- tmux the tmux provider hands yanks to the outer terminal (set-clipboard on) and reads its
-- clipboard back with refresh-client -l; without tmux, OSC 52 does both directly.
if vim.env.SSH_CONNECTION or vim.env.SSH_TTY then
  vim.g.clipboard = vim.env.TMUX and "tmux" or "osc52"
end
