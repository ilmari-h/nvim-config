local M = {}

local api = vim.api

function M.is_editor_win(win)
  if not api.nvim_win_is_valid(win) or api.nvim_win_get_config(win).relative ~= "" then
    return false
  end
  local buf = api.nvim_win_get_buf(win)
  local ft = vim.bo[buf].filetype
  if ft == "NvimTree" then
    return false
  end
  return vim.bo[buf].buftype == "" or ft == "dashboard"
end

--- Ordered left to right, then top to bottom.
function M.editor_wins(tab)
  local wins = vim.tbl_filter(M.is_editor_win, api.nvim_tabpage_list_wins(tab or 0))
  table.sort(wins, function(a, b)
    local pa, pb = api.nvim_win_get_position(a), api.nvim_win_get_position(b)
    if pa[2] ~= pb[2] then
      return pa[2] < pb[2]
    end
    return pa[1] < pb[1]
  end)
  return wins
end

--- Searches the current tab page first.
function M.find_win(buf, except)
  local cur = api.nvim_get_current_tabpage()
  local tabs = api.nvim_list_tabpages()
  table.sort(tabs, function(a, b)
    return a == cur and b ~= cur
  end)
  for _, tab in ipairs(tabs) do
    for _, win in ipairs(M.editor_wins(tab)) do
      if win ~= except and api.nvim_win_get_buf(win) == buf then
        return win
      end
    end
  end
end

function M.is_scratch(buf)
  return api.nvim_buf_get_name(buf) == ""
    and vim.bo[buf].buftype == ""
    and not vim.bo[buf].modified
    and api.nvim_buf_line_count(buf) == 1
    and api.nvim_buf_get_lines(buf, 0, 1, false)[1] == ""
end

local function is_placeholder(win)
  local buf = api.nvim_win_get_buf(win)
  return M.is_scratch(buf) or vim.bo[buf].filetype == "dashboard"
end

function M.goto_win(win)
  api.nvim_set_current_tabpage(api.nvim_win_get_tabpage(win))
  api.nvim_set_current_win(win)
end

function M.show(win, buf)
  local old = api.nvim_win_get_buf(win)
  if old == buf then
    return
  end
  vim.bo[buf].buflisted = true
  api.nvim_win_call(win, function()
    vim.cmd("buffer " .. buf)
  end)
  if api.nvim_buf_is_valid(old) and M.is_scratch(old) and #vim.fn.win_findbuf(old) == 0 then
    api.nvim_buf_delete(old, {})
  end
end

function M.jump(win, pos)
  if pos then
    pcall(api.nvim_win_set_cursor, win, { pos[1], math.max((pos[2] or 1) - 1, 0) })
    api.nvim_win_call(win, function()
      vim.cmd("normal! zz")
    end)
  end
end

--- Window for a file that is not visible: the empty window of this tab page, or a new tab page.
function M.fresh_win(new_tab)
  local here = M.editor_wins(0)
  if not new_tab and #here == 1 and is_placeholder(here[1]) then
    return here[1]
  end
  if #here == 0 then
    vim.cmd("botright vnew")
  else
    vim.cmd("tabnew")
  end
  return api.nvim_get_current_win()
end

function M.open(path, opts)
  opts = opts or {}
  local buf = vim.fn.bufadd(path)
  local win = M.find_win(buf)
  if not win then
    win = M.fresh_win(opts.new_tab)
    M.show(win, buf)
  end
  M.goto_win(win)
  M.jump(win, opts.pos)
end

function M.step(delta)
  local wins = M.editor_wins(0)
  local idx
  for i, win in ipairs(wins) do
    if win == api.nvim_get_current_win() then
      idx = i
    end
  end
  local target
  if idx then
    target = wins[idx + delta]
  else
    target = delta > 0 and wins[1] or wins[#wins]
  end
  if not target then
    local tabs = api.nvim_list_tabpages()
    local cur = vim.fn.tabpagenr()
    local next_tab = tabs[(cur - 1 + delta) % #tabs + 1]
    local next_wins = M.editor_wins(next_tab)
    target = delta > 0 and next_wins[1] or next_wins[#next_wins]
    if not target then
      api.nvim_set_current_tabpage(next_tab)
      return
    end
  end
  M.goto_win(target)
end

--- Returns false when the user cancels.
local function confirm_unsaved(buf)
  if not vim.bo[buf].modified or #vim.fn.win_findbuf(buf) > 1 then
    return true
  end
  local choice = vim.fn.confirm("Save changes to " .. vim.fn.bufname(buf) .. "?", "&Yes\n&No\n&Cancel")
  if choice == 1 then
    api.nvim_buf_call(buf, function()
      vim.cmd.write()
    end)
  end
  return choice == 1 or choice == 2
end

local function drop_if_hidden(buf)
  if api.nvim_buf_is_valid(buf) and #vim.fn.win_findbuf(buf) == 0 then
    pcall(api.nvim_buf_delete, buf, { force = true })
  end
end

function M.close_win(win)
  win = win or api.nvim_get_current_win()
  if not M.is_editor_win(win) then
    return
  end
  local buf = api.nvim_win_get_buf(win)
  if not confirm_unsaved(buf) then
    return
  end
  local tab = api.nvim_win_get_tabpage(win)
  if #M.editor_wins(tab) > 1 then
    api.nvim_win_close(win, true)
  elseif #api.nvim_list_tabpages() > 1 then
    vim.cmd("tabclose! " .. api.nvim_tabpage_get_number(tab))
  else
    api.nvim_win_call(win, function()
      vim.cmd("enew!")
    end)
  end
  drop_if_hidden(buf)
end

function M.close_tab(tab)
  local bufs = vim.tbl_map(api.nvim_win_get_buf, M.editor_wins(tab))
  for _, buf in ipairs(bufs) do
    if not confirm_unsaved(buf) then
      return
    end
  end
  if #api.nvim_list_tabpages() > 1 then
    vim.cmd("tabclose! " .. api.nvim_tabpage_get_number(tab))
  else
    for _, win in ipairs(M.editor_wins(tab)) do
      if #M.editor_wins(tab) > 1 then
        api.nvim_win_close(win, true)
      else
        api.nvim_win_call(win, function()
          vim.cmd("enew!")
        end)
      end
    end
  end
  for _, buf in ipairs(bufs) do
    drop_if_hidden(buf)
  end
end

--- Takes a window out of its tab page without a prompt, and closes the tab page when it is empty.
function M.detach(win)
  local tab = api.nvim_win_get_tabpage(win)
  if #M.editor_wins(tab) > 1 then
    api.nvim_win_close(win, true)
  elseif #api.nvim_list_tabpages() > 1 then
    vim.cmd("tabclose! " .. api.nvim_tabpage_get_number(tab))
  end
end

M.guard_paused = false

function M.without_guard(fn)
  M.guard_paused = true
  local ok, err = pcall(fn)
  M.guard_paused = false
  if not ok then
    error(err)
  end
end

--- A file shown in a second window goes back out of that window, and the cursor goes to the first window.
local function dedupe(win, buf)
  if not M.is_editor_win(win) or api.nvim_win_get_buf(win) ~= buf or vim.bo[buf].buftype ~= "" then
    return
  end
  local existing = M.find_win(buf, win)
  if not existing then
    return
  end
  local alt = api.nvim_win_call(win, function()
    return vim.fn.bufnr("#")
  end)
  local tab = api.nvim_win_get_tabpage(win)
  if alt > 0 and alt ~= buf and vim.bo[alt].buflisted and not M.find_win(alt) then
    M.show(win, alt)
  elseif #M.editor_wins(tab) > 1 then
    api.nvim_win_close(win, true)
  elseif #api.nvim_list_tabpages() > 1 then
    vim.cmd("tabclose! " .. api.nvim_tabpage_get_number(tab))
  else
    M.show(win, api.nvim_create_buf(true, false))
  end
  M.goto_win(existing)
end

api.nvim_create_autocmd("BufWinEnter", {
  group = api.nvim_create_augroup("tabs-no-duplicates", { clear = true }),
  callback = function(args)
    if M.guard_paused then
      return
    end
    local win = api.nvim_get_current_win()
    vim.schedule(function()
      if not M.guard_paused and api.nvim_win_is_valid(win) then
        dedupe(win, args.buf)
      end
    end)
  end,
})

local last_editor_win = {}

--- Moves the cursor out of nvim-tree to the last used file window of the current tab page.
function M.leave_tree()
  local cur = api.nvim_get_current_win()
  if vim.bo[api.nvim_win_get_buf(cur)].filetype ~= "NvimTree" then
    return
  end
  local tab = api.nvim_get_current_tabpage()
  local target = last_editor_win[tab]
  if not (target and M.is_editor_win(target) and api.nvim_win_get_tabpage(target) == tab) then
    target = M.editor_wins(tab)[1]
  end
  if target then
    api.nvim_set_current_win(target)
  end
end

local focus_group = api.nvim_create_augroup("tabs-leave-tree", { clear = true })

api.nvim_create_autocmd("WinEnter", {
  group = focus_group,
  callback = function()
    local win = api.nvim_get_current_win()
    if M.is_editor_win(win) then
      last_editor_win[api.nvim_get_current_tabpage()] = win
    end
  end,
})

api.nvim_create_autocmd("TabEnter", {
  group = focus_group,
  callback = function()
    vim.schedule(M.leave_tree)
  end,
})

api.nvim_create_autocmd("WinClosed", {
  group = focus_group,
  callback = function(args)
    if vim.bo[args.buf].buftype == "" and vim.bo[args.buf].filetype ~= "NvimTree" then
      vim.schedule(M.leave_tree)
    end
  end,
})

api.nvim_create_autocmd("TabClosed", {
  group = focus_group,
  callback = function()
    for tab in pairs(last_editor_win) do
      if not api.nvim_tabpage_is_valid(tab) then
        last_editor_win[tab] = nil
      end
    end
  end,
})

function M.label(tab)
  local names = vim.tbl_map(function(win)
    local name = vim.fs.basename(api.nvim_buf_get_name(api.nvim_win_get_buf(win)))
    return name ~= "" and name or "[No Name]"
  end, M.editor_wins(tab))
  return #names > 0 and table.concat(names, " | ") or nil
end

return M
