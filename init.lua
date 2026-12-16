vim.schedule(function()
  require("options")
  require("keymaps")
end)

require("options_pre")
require("autocmds.projects")
require("autocmds.sessions")
require("configs.lazy")
