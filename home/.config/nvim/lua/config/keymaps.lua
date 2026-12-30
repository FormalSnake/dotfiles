local map = vim.keymap.set

-- The same keys walk nvim splits and tmux panes (home/.config/tmux/tmux.conf sends them here
-- while the pane runs nvim).
local ss = require("smart-splits")
for key, dir in pairs({ h = "left", j = "down", k = "up", l = "right" }) do
  map({ "n", "t" }, "<C-" .. key .. ">", ss["move_cursor_" .. dir], { desc = "Go to " .. dir .. " window" })
end
for key, dir in pairs({ Left = "left", Down = "down", Up = "up", Right = "right" }) do
  map({ "n", "t" }, "<C-M-" .. key .. ">", ss["move_cursor_" .. dir], { desc = "Go to " .. dir .. " window" })
  map({ "n", "t" }, "<C-M-S-" .. key .. ">", ss["resize_" .. dir], { desc = "Resize " .. dir })
end

map("n", "<leader>p", "<cmd>PasteImage<cr>", { desc = "Paste image from clipboard" })
