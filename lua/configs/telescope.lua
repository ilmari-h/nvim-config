local function config()
  local file_mappings = require("picker_open").mappings

  local options = {
    pickers = {
      find_files = {
        mappings = file_mappings,
        find_command = { "rg", "--files", "--hidden", "--glob", "!**/.git/*" },
      },
      live_grep = {
        mappings = file_mappings,
        additional_args = { "--hidden", "--glob", "!**/.git/*" },
      },
      lsp_references = { mappings = file_mappings, include_declaration = false },
      lsp_incoming_calls = { mappings = file_mappings },
      lsp_definitions = { mappings = file_mappings, jump_type = "never" },
      lsp_implementations = { mappings = file_mappings, jump_type = "never" },
    },
  }

  return options
end

return config
