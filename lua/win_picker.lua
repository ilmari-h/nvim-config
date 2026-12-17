local M = {}

local api = vim.api

local function collect()
  local tabs_mod = require("tabs")
  local cur_win = api.nvim_get_current_win()
  local items = {}
  for tab_nr, tab in ipairs(api.nvim_list_tabpages()) do
    for win_nr, win in ipairs(tabs_mod.editor_wins(tab)) do
      local buf = api.nvim_win_get_buf(win)
      local name = api.nvim_buf_get_name(buf)
      local cursor = api.nvim_win_get_cursor(win)
      table.insert(items, {
        win = win,
        tab_nr = tab_nr,
        win_nr = win_nr,
        path = name ~= "" and name or nil,
        label = name ~= "" and vim.fn.fnamemodify(name, ":~:.") or "[No Name]",
        lnum = cursor[1],
        col = cursor[2] + 1,
        current = win == cur_win,
      })
    end
  end
  return items
end

function M.open(opts)
  opts = opts or {}
  local pickers = require("telescope.pickers")
  local finders = require("telescope.finders")
  local conf = require("telescope.config").values
  local actions = require("telescope.actions")
  local state = require("telescope.actions.state")

  pickers
    .new(opts, {
      prompt_title = "Windows",
      finder = finders.new_table({
        results = collect(),
        entry_maker = function(item)
          local display = string.format(
            "%s %d.%d  %s:%d",
            item.current and "*" or " ",
            item.tab_nr,
            item.win_nr,
            item.label,
            item.lnum
          )
          return {
            value = item,
            display = display,
            ordinal = item.tab_nr .. " " .. item.label,
            filename = item.path,
            lnum = item.lnum,
            col = item.col,
          }
        end,
      }),
      sorter = conf.generic_sorter(opts),
      previewer = conf.grep_previewer(opts),
      attach_mappings = function(prompt_bufnr)
        actions.select_default:replace(function()
          local entry = state.get_selected_entry()
          actions.close(prompt_bufnr)
          if entry and api.nvim_win_is_valid(entry.value.win) then
            require("tabs").goto_win(entry.value.win)
          end
        end)
        return true
      end,
    })
    :find()
end

return M
