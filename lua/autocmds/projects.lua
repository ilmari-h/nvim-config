local projects = require("projects")

projects.add(vim.fn.getcwd())

vim.api.nvim_create_autocmd("DirChanged", {
  group = vim.api.nvim_create_augroup("recent-projects", { clear = true }),
  pattern = "global",
  callback = function()
    projects.add(vim.fn.getcwd())
  end,
})
