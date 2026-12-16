vim.o.sessionoptions = "curdir,folds,tabpages,winsize,globals"

vim.api.nvim_create_autocmd("BufWritePost", {
  group = vim.api.nvim_create_augroup("sessions-autosave", { clear = true }),
  callback = function()
    require("sessions").save()
  end,
})
