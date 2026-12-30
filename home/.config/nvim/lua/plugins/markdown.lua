return {
  {
    "MeanderingProgrammer/render-markdown.nvim",
    opts = {
      file_types = { "markdown", "mdx" },
      heading = { sign = false, width = "block", left_pad = 1, right_pad = 2, icons = { "󰉫 ", "󰉬 ", "󰉭 ", "󰉮 ", "󰉯 ", "󰉰 " } },
      code = { sign = false, width = "block", border = "thin", left_pad = 1, right_pad = 2, min_width = 60 },
      bullet = { icons = { "•", "◦", "▪", "▫" } },
      checkbox = {
        custom = {
          todo = { raw = "[-]", rendered = "󰥔 ", highlight = "RenderMarkdownTodo" },
          important = { raw = "[!]", rendered = "󰀦 ", highlight = "RenderMarkdownWarn" },
        },
      },
      pipe_table = { preset = "round" },
      completions = { blink = { enabled = true } },
    },
  },

  -- Images, LaTeX and Mermaid drawn in the buffer with the kitty graphics protocol, which Ghostty
  -- speaks. Inside tmux it needs allow-passthrough (tmux.conf).
  {
    "folke/snacks.nvim",
    opts = {
      image = {
        enabled = true,
        doc = { enabled = true, inline = true, float = true, max_width = 80, max_height = 30 },
        math = { enabled = true },
      },
    },
  },

  -- <leader>p saves the clipboard image next to the note and inserts the link.
  {
    "HakonHarnes/img-clip.nvim",
    cmd = "PasteImage",
    opts = {
      default = { dir_path = "assets", relative_to_current_file = true, prompt_for_file_name = false, use_absolute_path = false },
    },
  },

  -- List continuation, renumbering and checkbox toggling.
  {
    "bullets-vim/bullets.vim",
    ft = { "markdown", "text", "gitcommit" },
    init = function()
      vim.g.bullets_enabled_file_types = { "markdown", "text", "gitcommit" }
      vim.g.bullets_checkbox_markers = " -x"
      vim.g.bullets_outline_levels = { "ROM", "ABC", "num", "abc", "rom", "std-" }
    end,
  },

  -- Table editing: cells realign while typing, <Tab> moves between them.
  {
    "dhruvasagar/vim-table-mode",
    ft = "markdown",
    init = function()
      vim.g.table_mode_corner = "|"
      vim.g.table_mode_syntax = 0
      vim.g.table_mode_map_prefix = "<leader>mt"
    end,
  },

  {
    "folke/which-key.nvim",
    opts = { spec = { { "<leader>m", group = "markdown" } } },
  },
}
