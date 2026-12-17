local function config()
  local options = {
    tab = { sync = { open = true, close = true } },
    actions = {
      expand_all = { exclude = { ".git" } },
    },
    filters = {
      custom = function(path)
        return require("tree_git_filter").hide(path)
      end,
    },
    on_attach = function(bufnr)
      local api = require("nvim-tree.api")
      api.config.mappings.default_on_attach(bufnr)

      local function open(keep_focus)
        return function()
          local node = api.tree.get_node_under_cursor()
          if not node or node.type ~= "file" then
            api.node.open.edit()
            return
          end
          require("tabs").open(node.absolute_path)
          if keep_focus then
            vim.schedule(function()
              vim.schedule(api.tree.focus)
            end)
          end
        end
      end

      local function map(lhs, fn, desc)
        vim.keymap.set("n", lhs, fn, { buffer = bufnr, noremap = true, nowait = true, desc = "nvim-tree: " .. desc })
      end
      map("<CR>", open(false), "Open in Tab Page")
      map("o", open(false), "Open in Tab Page")
      map("<2-LeftMouse>", open(false), "Open in Tab Page")
      map("<C-CR>", open(true), "Open in Tab Page, Keep Focus")
      map("<leader>G", require("tree_git_filter").toggle, "Toggle Show Only Git Changes")

      local function any_open(nodes)
        for _, node in ipairs(nodes or {}) do
          if node.type == "directory" and node.open then
            return true
          end
        end
        return false
      end
      map("E", function()
        if any_open(api.tree.get_nodes().nodes) then
          api.tree.collapse_all()
        else
          api.tree.expand_all(require("nvim-tree.core").get_explorer())
        end
      end, "Toggle Expand All / Collapse All")
    end,
  }

  return options
end

return config
