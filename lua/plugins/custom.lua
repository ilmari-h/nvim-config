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
      require("kanagawa").setup({ theme = "dragon" })
      vim.cmd.colorscheme("kanagawa-dragon")
    end,
  },

  { -- Fuzzy finder
    "nvim-telescope/telescope.nvim",
    cmd = "Telescope",
    dependencies = { "nvim-lua/plenary.nvim" },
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
    },
  },

  { -- File explorer
    "nvim-tree/nvim-tree.lua",
    cmd = "NvimTreeToggle",
    dependencies = { "nvim-tree/nvim-web-devicons" },
    opts = {},
    keys = {
      { "<leader>e", "<cmd>NvimTreeToggle<CR>", desc = "NvimTree Toggle" },
    },
  },

  -- { -- Git integration for buffers
  --   "lewis6991/gitsigns.nvim",
  --   event = "VeryLazy",
  --   opts = {},
  -- },
}
