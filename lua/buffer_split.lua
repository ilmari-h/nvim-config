local M = {}

local api = vim.api
local tabs = require("tabs")

local function other_buffers(primary)
  local infos = vim.tbl_filter(function(info)
    return info.bufnr ~= primary and info.name ~= "" and vim.bo[info.bufnr].buftype == ""
  end, vim.fn.getbufinfo({ buflisted = 1 }))
  table.sort(infos, function(a, b)
    return a.lastused > b.lastused
  end)
  return vim.tbl_map(function(info)
    return info.bufnr
  end, infos)
end

function M.pick(bufs, on_choice)
  require("lazy").load({ plugins = { "telescope.nvim" } })
  local pickers = require("telescope.pickers")
  local finders = require("telescope.finders")
  local conf = require("telescope.config").values
  local actions = require("telescope.actions")
  local state = require("telescope.actions.state")
  local displayer = require("telescope.pickers.entry_display").create({
    separator = "  ",
    items = { { width = 2 }, { width = 30 }, { remaining = true } },
  })
  local devicons = require("nvim-web-devicons")

  pickers
    .new(require("telescope.themes").get_dropdown({ previewer = false }), {
      prompt_title = "Split With",
      finder = finders.new_table({
        results = bufs,
        entry_maker = function(buf)
          local path = api.nvim_buf_get_name(buf)
          local name = vim.fs.basename(path)
          local icon, icon_hl = devicons.get_icon(name, vim.fn.fnamemodify(name, ":e"), { default = true })
          return {
            value = buf,
            ordinal = name .. " " .. path,
            display = function()
              return displayer({
                { icon, icon_hl },
                { name .. (vim.bo[buf].modified and " ●" or ""), "TelescopeResultsIdentifier" },
                { vim.fn.fnamemodify(path, ":~:.:h"), "Comment" },
              })
            end,
          }
        end,
      }),
      sorter = conf.generic_sorter({}),
      attach_mappings = function(prompt_bufnr)
        actions.select_default:replace(function()
          local entry = state.get_selected_entry()
          actions.close(prompt_bufnr)
          if entry then
            on_choice(entry.value)
          end
        end)
        return true
      end,
    })
    :find()
end

--- Puts a chosen buffer to the right of `primary`, in the tab page of `primary`.
--- When both are in the same tab page, the two windows swap buffers.
--- When the chosen buffer is in another tab page, it moves here.
---@param primary integer
---@param opts? { pos?: integer[] }
function M.split(primary, opts)
  opts = opts or {}
  local others = other_buffers(primary)

  if #others == 0 then
    tabs.open(api.nvim_buf_get_name(primary), opts)
    vim.notify("No other open buffer to split with")
    return
  end

  M.pick(others, function(other)
    local primary_win = tabs.find_win(primary)
    if not primary_win then
      primary_win = tabs.fresh_win()
      tabs.show(primary_win, primary)
    end
    tabs.goto_win(primary_win)

    local other_win = tabs.find_win(other, primary_win)
    if other_win and api.nvim_win_get_tabpage(other_win) == api.nvim_win_get_tabpage(primary_win) then
      tabs.without_guard(function()
        tabs.show(other_win, primary)
        tabs.show(primary_win, other)
      end)
      primary_win = other_win
    else
      if other_win then
        tabs.detach(other_win)
      end
      api.nvim_win_call(primary_win, function()
        vim.cmd("rightbelow vsplit")
        vim.cmd("buffer " .. other)
      end)
    end
    tabs.goto_win(primary_win)
    tabs.jump(primary_win, opts.pos)
  end)
end

function M.from_current()
  if vim.bo.filetype == "NvimTree" then
    local node = require("nvim-tree.api").tree.get_node_under_cursor()
    if not node or node.type ~= "file" then
      vim.notify("Put the cursor on a file")
      return
    end
    M.split(vim.fn.bufadd(node.absolute_path))
  elseif tabs.is_editor_win(api.nvim_get_current_win()) then
    M.split(api.nvim_get_current_buf())
  end
end

function M.from_telescope(prompt_bufnr)
  local entry = require("telescope.actions.state").get_selected_entry()
  require("telescope.actions").close(prompt_bufnr)
  if not entry then
    return
  end
  local path = require("telescope.from_entry").path(entry, false, false)
  if not path then
    return
  end
  local pos = entry.lnum and { entry.lnum, entry.col }
  vim.schedule(function()
    M.split(vim.fn.bufadd(path), { pos = pos })
  end)
end

return M
