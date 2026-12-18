-- Custom plugin definitions for additions outside the distribution defaults.

return {
  { -- Dashboard
    "nvimdev/dashboard-nvim",
    event = "UIEnter",
    opts = require("configs.dashboard-nvim"),
  },

  { -- Colorscheme
    "rebelot/kanagawa.nvim",
    lazy = false,
    config = function()
      require("kanagawa").setup({
        theme = "dragon",
        -- gitsigns links its word-diff groups to TermCursor (reverse video).
        overrides = function()
          return {
            GitSignsAddInline = { bg = "#3b4a35" },
            GitSignsDeleteInline = { bg = "#5c2e37" },
            GitSignsChangeInline = { link = "DiffText" },
          }
        end,
      })
      vim.cmd.colorscheme("kanagawa-dragon")
    end,
  },

  { -- Fuzzy finder
    "nvim-telescope/telescope.nvim",
    cmd = "Telescope",
    dependencies = { "nvim-lua/plenary.nvim" },
    opts = require("configs.telescope"),
    keys = {
      {
        "<leader>f",
        function()
          require("telescope.builtin").find_files()
        end,
        desc = "Telescope Find Files",
      },
      {
        "<leader>r",
        function()
          require("telescope.builtin").live_grep()
        end,
        desc = "Telescope Live Grep",
      },
      {
        "<leader>s",
        function()
          require("symbol_picker").open()
        end,
        desc = "Telescope Document Symbols (Sorted)",
      },
      {
        "<leader>tf",
        function()
          require("win_picker").open()
        end,
        desc = "Telescope Find Window (All Tab Pages)",
      },
    },
  },

  { -- File explorer
    "nvim-tree/nvim-tree.lua",
    cmd = { "NvimTreeOpen", "NvimTreeToggle", "NvimTreeFindFileToggle" },
    dependencies = { "nvim-tree/nvim-web-devicons" },
    opts = require("configs.nvim-tree"),
    keys = {
      { "<leader>e", "<cmd>NvimTreeFindFileToggle<CR>", desc = "NvimTree Toggle (Reveal Current File)" },
    },
  },

  { -- Buffer tabs
    "akinsho/bufferline.nvim",
    version = "*",
    event = "VeryLazy",
    dependencies = { "nvim-tree/nvim-web-devicons" },
    opts = require("configs.bufferline"),
  },

  { -- LSP progress
    "j-hui/fidget.nvim",
    event = "LspAttach",
    opts = require("configs.fidget"),
  },

  { -- Git integration for buffers
    "lewis6991/gitsigns.nvim",
    event = { "BufNewFile", "BufReadPre" },
    opts = require("configs.gitsigns"),
    keys = {
      {
        "<leader>G",
        function()
          require("gitsigns").diffthis(nil, { unified = true })
        end,
        desc = "Git Toggle Inline Diff",
      },
    },
  },
}
