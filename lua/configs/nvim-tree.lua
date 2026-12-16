local function config()
  local options = {
    tab = { sync = { open = true, close = true } },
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
    end,
  }

  return options
end

return config
