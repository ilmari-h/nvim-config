local function config()
  local options = {
    progress = {
      suppress_on_insert = true,
      ignore_done_already = true,
      display = {
        render_limit = 1,
        done_ttl = 1,
        done_icon = "✓",
        format_message = function(msg)
          if msg.done then
            return ""
          end
          return type(msg.percentage) == "number" and string.format("%.0f%%", msg.percentage) or ""
        end,
        format_annote = function()
          return nil
        end,
      },
    },
    notification = {
      window = { winblend = 0 },
    },
  }

  return options
end

return config
