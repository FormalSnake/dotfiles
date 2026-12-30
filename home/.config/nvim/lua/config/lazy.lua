local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not vim.uv.fs_stat(lazypath) then
  -- The first start checks lazy.nvim out at the commit lazy-lock.json names, like every plugin after it.
  local lock = vim.json.decode(table.concat(vim.fn.readfile(vim.fn.stdpath("config") .. "/lazy-lock.json"), "\n"))
  local commit = lock["lazy.nvim"].commit
  local out = vim.fn.system({ "git", "clone", "--filter=blob:none", "--no-checkout", "https://github.com/folke/lazy.nvim.git", lazypath })
  if vim.v.shell_error == 0 then
    out = vim.fn.system({ "git", "-C", lazypath, "checkout", "--detach", commit })
  end
  if vim.v.shell_error ~= 0 then
    vim.fn.delete(lazypath, "rf")
    error("lazy.nvim at " .. commit .. " could not be fetched:\n" .. out)
  end
end
vim.opt.rtp:prepend(lazypath)

-- LazyVim writes its news state here, read when its plugin spec loads; the config directory
-- belongs to the dotfiles spec.
vim.g.lazyvim_json = vim.fn.stdpath("state") .. "/lazyvim.json"

require("lazy").setup({
  spec = {
    { "LazyVim/LazyVim", import = "lazyvim.plugins" },
    { import = "lazyvim.plugins.extras.lang.markdown" },
    { import = "lazyvim.plugins.extras.lang.typescript" },
    { import = "lazyvim.plugins.extras.lang.json" },
    { import = "lazyvim.plugins.extras.lang.yaml" },
    { import = "lazyvim.plugins.extras.lang.toml" },
    { import = "lazyvim.plugins.extras.lang.rust" },
    { import = "lazyvim.plugins.extras.lang.go" },
    { import = "lazyvim.plugins.extras.lang.docker" },
    { import = "lazyvim.plugins.extras.lang.tailwind" },
    { import = "lazyvim.plugins.extras.lang.astro" },
    { import = "lazyvim.plugins.extras.lang.git" },
    { import = "lazyvim.plugins.extras.linting.eslint" },
    { import = "lazyvim.plugins.extras.formatting.prettier" },
    { import = "lazyvim.plugins.extras.ui.treesitter-context" },
    { import = "lazyvim.plugins.extras.util.mini-hipatterns" },
    { import = "plugins" },
  },
  defaults = { lazy = false, version = false },
  -- The dotfiles spec owns lazy-lock.json: plugins move when the lock in the spec moves.
  checker = { enabled = false },
  change_detection = { notify = false },
  install = { colorscheme = { "terminal" } },
  ui = { border = "rounded", backdrop = 100 },
  performance = {
    rtp = { disabled_plugins = { "gzip", "tarPlugin", "tohtml", "tutor", "zipPlugin" } },
  },
})
