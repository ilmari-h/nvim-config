local M = {}

local api = vim.api
local session_dir = vim.fn.stdpath("state") .. "/sessions"

local function file_for(cwd)
  local name = vim.fs.normalize(cwd):gsub("/", "%%")
  return session_dir .. "/" .. name .. ".vim"
end

function M.exists(cwd)
  return vim.uv.fs_stat(file_for(cwd)) ~= nil
end

local function has_files()
  local tabs = require("tabs")
  for _, tab in ipairs(api.nvim_list_tabpages()) do
    for _, win in ipairs(tabs.editor_wins(tab)) do
      if api.nvim_buf_get_name(api.nvim_win_get_buf(win)) ~= "" then
        return true
      end
    end
  end
  return false
end

function M.save()
  local cwd = vim.fn.getcwd()
  if cwd == vim.fs.normalize("~") or cwd == "/" or not has_files() then
    return
  end
  vim.fn.mkdir(session_dir, "p")
  local view = package.loaded["nvim-tree.view"]
  vim.g.SessionTreeOpen = (view and view.is_visible({ any_tabpage = true })) and 1 or 0
  local ok, err = pcall(vim.cmd, "mksession! " .. vim.fn.fnameescape(file_for(cwd)))
  if not ok then
    vim.notify("Cannot save the session: " .. err, vim.log.levels.WARN)
  end
end

function M.load(cwd)
  local tabs = require("tabs")
  tabs.guard_paused = true
  vim.g.SessionTreeOpen = 0
  local ok, err = pcall(vim.cmd, "silent source " .. vim.fn.fnameescape(file_for(cwd)))
  vim.schedule(function()
    tabs.guard_paused = false
    if vim.g.SessionTreeOpen == 1 then
      local win = api.nvim_get_current_win()
      vim.cmd("NvimTreeOpen")
      if api.nvim_win_is_valid(win) then
        api.nvim_set_current_win(win)
      end
    end
  end)
  if not ok then
    vim.notify("Cannot load the session: " .. err, vim.log.levels.WARN)
  end
end

return M
