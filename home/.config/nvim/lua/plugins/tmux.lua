return {
  -- One set of keys for nvim splits and tmux panes. The backend marks the pane with @pane-is-vim,
  -- which tmux.conf reads to decide whether a key goes to nvim or moves the pane focus. It only
  -- marks the pane when the plugin loads, so it is never lazy.
  {
    "smart-splits-nvim/smart-splits.nvim",
    lazy = false,
    dependencies = {
      { "smart-splits-nvim/backend-tmux", main = "smart-splits-backend-tmux", opts = { resize_amount = 5 } },
    },
    opts = {
      -- Outside tmux there is no backend to name, and naming one that does not detect warns.
      mux = vim.env.TMUX and { backend = "smart-splits-backend-tmux" } or nil,
      move = { at_edge = "stop" },
      resize = { amount = 5 },
    },
  },
}
