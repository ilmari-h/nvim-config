local function config()
  local bar = { text = "▎" }
  local options = {
    signs = {
      add = bar,
      change = bar,
      delete = { text = "▁" },
      topdelete = { text = "▔" },
      changedelete = bar,
      untracked = { text = "┆" },
    },
    signs_staged_enable = false,
  }

  return options
end

return config
