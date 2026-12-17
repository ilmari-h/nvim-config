local M = {}

local active = false
local keep = {}

local function changed_paths(dir)
  local top = vim.system({ "git", "-C", dir, "rev-parse", "--show-toplevel" }, { text = true }):wait()
  if top.code ~= 0 then
    return nil
  end
  local root = vim.trim(top.stdout)
  local res = vim.system({ "git", "-C", root, "status", "--porcelain=v1", "-z", "--untracked-files=all" }):wait()
  if res.code ~= 0 then
    return nil
  end

  local paths = {}
  local entries = vim.split(res.stdout, "\0", { trimempty = true })
  local i = 1
  while i <= #entries do
    local entry = entries[i]
    local xy = entry:sub(1, 2)
    table.insert(paths, root .. "/" .. entry:sub(4))
    -- Renames and copies put the source path in the next NUL field.
    if xy:find("[RC]") then
      i = i + 1
    end
    i = i + 1
  end
  return paths, root
end

-- nvim-tree refreshes only open folders on reload. A closed folder keeps its
-- cached children, so drop them to make the next expand apply the filter.
local function drop_closed_children(node)
  for _, child in ipairs(node.nodes or {}) do
    if child.nodes then
      if child.open then
        drop_closed_children(child)
      else
        child.nodes = {}
      end
    end
  end
end

local function refresh()
  local explorer = require("nvim-tree.core").get_explorer()
  if explorer then
    -- collapse_all also closes the root, and then reload skips every subfolder.
    explorer.open = true
    drop_closed_children(explorer)
  end
  require("nvim-tree.api").tree.reload()
end

-- nvim-tree `filters.custom`: true hides the path.
function M.hide(path)
  return active and not keep[path]
end

function M.toggle()
  local api = require("nvim-tree.api")
  if active then
    active = false
    refresh()
    return
  end

  local node = api.tree.get_nodes()
  local paths, root = changed_paths(node and node.absolute_path or vim.fn.getcwd())
  if not paths then
    vim.notify("Git filter: not a git repository", vim.log.levels.WARN)
    return
  end
  if #paths == 0 then
    vim.notify("Git filter: no changed files", vim.log.levels.INFO)
    return
  end

  keep = {}
  for _, path in ipairs(paths) do
    path = path:gsub("/$", "")
    keep[path] = true
    for parent in vim.fs.parents(path) do
      if keep[parent] or #parent < #root then
        break
      end
      keep[parent] = true
    end
  end
  active = true
  refresh()
  -- With no argument, expand_all starts at the node under the cursor.
  api.tree.expand_all(require("nvim-tree.core").get_explorer())
end

return M
