local M = {}

local store = vim.fn.stdpath("data") .. "/recent_projects.json"
local max_entries = 50

local function read()
  local f = io.open(store, "r")
  if not f then
    return {}
  end
  local ok, list = pcall(vim.json.decode, f:read("*a"))
  f:close()
  if not ok or type(list) ~= "table" then
    return {}
  end
  return vim.tbl_filter(function(dir)
    return vim.fn.isdirectory(dir) == 1
  end, list)
end

local function write(list)
  local f = io.open(store, "w")
  if f then
    f:write(vim.json.encode(list))
    f:close()
  end
end

function M.add(dir)
  dir = vim.fs.normalize(dir)
  if dir == vim.fs.normalize("~") or dir == "/" then
    return
  end
  local list = vim.tbl_filter(function(d)
    return d ~= dir
  end, read())
  table.insert(list, 1, dir)
  write(vim.list_slice(list, 1, max_entries))
end

function M.remove(dir)
  write(vim.tbl_filter(function(d)
    return d ~= dir
  end, read()))
end

function M.open(dir)
  vim.cmd.cd(vim.fn.fnameescape(dir))
  local sessions = require("sessions")
  if sessions.exists(dir) then
    sessions.load(dir)
    return
  end
  if vim.bo.filetype == "dashboard" then
    vim.cmd.enew()
  end
  vim.cmd("NvimTreeOpen")
end

function M.pick()
  local pickers = require("telescope.pickers")
  local finders = require("telescope.finders")
  local conf = require("telescope.config").values
  local actions = require("telescope.actions")
  local state = require("telescope.actions.state")
  local entry_display = require("telescope.pickers.entry_display")

  local displayer = entry_display.create({
    separator = "  ",
    items = { { width = 2 }, { width = 28 }, { remaining = true } },
  })

  local function make_finder()
    return finders.new_table({
      results = read(),
      entry_maker = function(dir)
        local name = vim.fs.basename(dir)
        return {
          value = dir,
          ordinal = name .. " " .. dir,
          display = function()
            return displayer({
              { "", "Directory" },
              { name, "TelescopeResultsIdentifier" },
              { vim.fn.fnamemodify(dir, ":~"), "Comment" },
            })
          end,
        }
      end,
    })
  end

  pickers
    .new(require("telescope.themes").get_dropdown({ previewer = false, layout_config = { width = 0.6 } }), {
      prompt_title = "Recent Projects  (<C-d> remove)",
      finder = make_finder(),
      sorter = conf.generic_sorter({}),
      attach_mappings = function(bufnr, map)
        actions.select_default:replace(function()
          local entry = state.get_selected_entry()
          actions.close(bufnr)
          if entry then
            M.open(entry.value)
          end
        end)
        map({ "i", "n" }, "<C-d>", function()
          local entry = state.get_selected_entry()
          if entry then
            M.remove(entry.value)
            state.get_current_picker(bufnr):refresh(make_finder(), { reset_prompt = false })
          end
        end)
        return true
      end,
    })
    :find()
end

return M
