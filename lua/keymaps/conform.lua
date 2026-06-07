local map = vim.keymap.set
map("n", "<leader>cf", function()
  require("conform").format()
end, { desc = "Conform Format" })
