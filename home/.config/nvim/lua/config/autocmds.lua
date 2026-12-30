local group = vim.api.nvim_create_augroup("kyan", {})

vim.api.nvim_create_autocmd("FileType", {
  group = group,
  pattern = { "markdown", "mdx" },
  callback = function()
    vim.opt_local.wrap = true
    vim.opt_local.linebreak = true
    vim.opt_local.breakindent = true
    vim.opt_local.conceallevel = 2
    vim.opt_local.textwidth = 0
  end,
})
