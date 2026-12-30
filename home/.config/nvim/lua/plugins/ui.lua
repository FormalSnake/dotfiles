local sidebar = { "snacks_layout_box", "snacks_picker_list", "snacks_picker_input" }

return {
  { "LazyVim/LazyVim", opts = { colorscheme = "terminal" } },
  { "folke/tokyonight.nvim", enabled = false },
  { "catppuccin/nvim", enabled = false },
  -- config/statusline.lua draws both bars from the colorscheme's own groups.
  { "nvim-lualine/lualine.nvim", enabled = false },
  { "akinsho/bufferline.nvim", enabled = false },

  {
    "folke/snacks.nvim",
    opts = {
      scroll = { enabled = false },
      indent = { indent = { char = "│" }, scope = { char = "│" }, animate = { enabled = false } },
      notifier = { style = "compact", top_down = false, margin = { bottom = 2, right = 1 } },
      dashboard = {
        preset = {
          header = table.concat({
            "███╗   ██╗██╗   ██╗██╗███╗   ███╗",
            "████╗  ██║██║   ██║██║████╗ ████║",
            "██╔██╗ ██║██║   ██║██║██╔████╔██║",
            "██║╚██╗██║╚██╗ ██╔╝██║██║╚██╔╝██║",
            "██║ ╚████║ ╚████╔╝ ██║██║ ╚═╝ ██║",
            "╚═╝  ╚═══╝  ╚═══╝  ╚═╝╚═╝     ╚═╝",
          }, "\n"),
        },
        sections = {
          { section = "header" },
          { section = "keys", gap = 1, padding = 1 },
          { icon = "\u{f07c} ", title = "Recent", section = "recent_files", cwd = true, limit = 5, indent = 2, padding = 1 },
          { section = "startup" },
        },
      },
      picker = {
        prompt = "\u{f002}  ",
        layout = { preset = "flat" },
        layouts = {
          -- Borderless panels told apart by shade, each with a filled title.
          flat = {
            layout = {
              box = "horizontal",
              backdrop = false,
              width = 0.86,
              height = 0.8,
              border = "none",
              {
                box = "vertical",
                { win = "input", height = 1, border = "solid", title = " {title} {live} {flags} ", title_pos = "center" },
                { win = "list", border = "solid" },
              },
              { win = "preview", title = " {preview:Preview} ", title_pos = "center", width = 0.55, border = "solid" },
            },
          },
          select = { layout = { backdrop = false, border = "solid" } },
          vscode = { layout = { backdrop = false } },
          -- The tree has no title row of its own: the tabline carries it (config/statusline.lua).
          sidebar = {
            layout = {
              backdrop = false,
              width = 34,
              min_width = 34,
              height = 0,
              position = "left",
              border = "none",
              box = "vertical",
              { win = "input", height = 1, border = "none" },
              { win = "list", border = "none" },
              { win = "preview", title = "{preview}", height = 0.4, border = "top" },
            },
          },
        },
        sources = {
          explorer = {
            layout = { preset = "sidebar", preview = false },
            win = {
              list = { wo = { winhighlight = "Normal:SnacksExplorer,NormalNC:SnacksExplorer,FloatBorder:SnacksExplorerBorder,CursorLine:SnacksPickerListCursorLine" } },
              input = { wo = { winhighlight = "Normal:SnacksExplorerInput,NormalNC:SnacksExplorerInput,FloatBorder:SnacksExplorerInputBorder" } },
            },
          },
        },
      },
    },
  },

  {
    "folke/noice.nvim",
    opts = {
      presets = { lsp_doc_border = true, command_palette = true, long_message_to_split = true },
      cmdline = { format = { cmdline = { icon = "\u{f120}" } } },
    },
  },

  {
    "folke/which-key.nvim",
    opts = { preset = "helix", win = { border = "solid" } },
  },

  {
    "saghen/blink.cmp",
    opts = {
      completion = {
        menu = {
          border = "solid",
          draw = {
            columns = { { "kind_icon" }, { "label", "label_description", gap = 1 }, { "kind" } },
          },
        },
        documentation = { window = { border = "solid" } },
      },
      signature = { enabled = true, window = { border = "solid" } },
    },
  },

  -- The buffer tabs are the tabline; the tree keeps its own panel.
  {
    "folke/snacks.nvim",
    init = function()
      vim.o.showtabline = 2
      vim.o.tabline = "%!v:lua.require'config.statusline'.tabline()"
      local events = { "BufAdd", "BufDelete", "BufWritePost", "WinNew", "WinClosed", "WinResized", "DiagnosticChanged", "LspAttach", "LspDetach" }
      if vim.fn.exists("##BufModifiedSet") == 1 then
        events[#events + 1] = "BufModifiedSet"
      end
      vim.api.nvim_create_autocmd(events, {
        callback = vim.schedule_wrap(function()
          vim.cmd.redrawtabline()
          vim.cmd.redrawstatus()
        end),
      })
      vim.api.nvim_create_autocmd("FileType", {
        pattern = sidebar,
        callback = function()
          vim.opt_local.statuscolumn = ""
        end,
      })
    end,
  },
}
