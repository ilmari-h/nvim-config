local function config()
  local function opener(new_tab)
    return function(prompt_bufnr)
      local entry = require("telescope.actions.state").get_selected_entry()
      require("telescope.actions").close(prompt_bufnr)
      local path = entry and require("telescope.from_entry").path(entry, false, false)
      if path then
        require("tabs").open(path, { pos = entry.lnum and { entry.lnum, entry.col }, new_tab = new_tab })
      end
    end
  end
  local open, open_tab = opener(false), opener(true)
  local function split_with(prompt_bufnr)
    require("buffer_split").from_telescope(prompt_bufnr)
  end
  local file_mappings = {
    i = { ["<CR>"] = open, ["<C-t>"] = open_tab, ["<C-x>"] = split_with },
    n = { ["<CR>"] = open, ["<C-t>"] = open_tab, ["<leader>x"] = split_with },
  }

  local options = {
    pickers = {
      find_files = { mappings = file_mappings },
      live_grep = { mappings = file_mappings },
      lsp_references = { mappings = file_mappings, include_declaration = false },
      lsp_incoming_calls = { mappings = file_mappings },
      lsp_definitions = { mappings = file_mappings, jump_type = "never" },
    },
  }

  return options
end

return config
