return {
  -- Language servers and formatters come from the dotfiles spec (modules/tools.star), the same
  -- pins on every host. Nothing is downloaded at runtime.
  { "mason-org/mason.nvim", enabled = false },
  { "mason-org/mason-lspconfig.nvim", enabled = false },

  {
    "neovim/nvim-lspconfig",
    opts = function(_, opts)
      opts.servers = vim.tbl_deep_extend("force", opts.servers or {}, {
        -- Its default log and meta directories are inside its own package, which is read-only in
        -- the fspec store.
        lua_ls = {
          cmd = {
            "lua-language-server",
            "--logpath=" .. vim.fn.stdpath("cache") .. "/lua-language-server/log",
            "--metapath=" .. vim.fn.stdpath("cache") .. "/lua-language-server/meta",
          },
        },
        html = {},
        cssls = {},
        bashls = {},
        taplo = {},
        -- Xcode's, so only a Mac has it.
        sourcekit = { filetypes = { "swift", "objc", "objcpp" } },
        -- lspconfig's default list includes markdown, which attaches it to every README in a
        -- repo with a package.json.
        tailwindcss = { filetypes_exclude = { "markdown", "mdx" } },
      })
      opts.diagnostics = vim.tbl_deep_extend("force", opts.diagnostics or {}, {
        virtual_text = { spacing = 2, source = "if_many", prefix = "●" },
        float = { border = "solid", source = "if_many" },
      })
      opts.inlay_hints = { enabled = false }
      -- A server whose binary this host lacks stays off instead of failing on every buffer.
      for name, server in pairs(opts.servers) do
        if name ~= "*" and type(server) == "table" and server.enabled ~= false then
          local cmd = server.cmd or (vim.lsp.config[name] or {}).cmd
          if type(cmd) == "table" and vim.fn.executable(cmd[1]) == 0 then
            server.enabled = false
          end
        end
      end
    end,
  },

  {
    "nvim-treesitter/nvim-treesitter",
    opts = function(_, opts)
      vim.list_extend(opts.ensure_installed, { "starlark", "fish", "swift", "css", "scss", "gitcommit", "latex", "kdl" })
      vim.treesitter.language.register("yaml", "yaml.docker-compose")
    end,
  },

  -- A linter this host lacks is skipped instead of reporting ENOENT on every save.
  {
    "mfussenegger/nvim-lint",
    opts = function(_, opts)
      opts.linters = opts.linters or {}
      for _, names in pairs(opts.linters_by_ft or {}) do
        for _, name in ipairs(names) do
          local linter = opts.linters[name] or {}
          local known = require("lint").linters[name]
          local cmd = linter.cmd or (type(known) == "table" and known.cmd) or name
          cmd = type(cmd) == "function" and cmd() or cmd
          linter.condition = linter.condition or function()
            return vim.fn.executable(cmd) == 1
          end
          opts.linters[name] = linter
        end
      end
    end,
  },

  {
    "stevearc/conform.nvim",
    opts = {
      formatters_by_ft = {
        go = { "gofumpt" },
        fish = { "fish_indent" },
        sh = { "shfmt" },
      },
    },
  },
}
