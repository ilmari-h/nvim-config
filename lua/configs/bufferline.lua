local function config()
  local tabs = require("tabs")

  local options = {
    options = {
      mode = "tabs",
      name_formatter = function(info)
        if info.tabnr then
          return tabs.label(info.tabnr)
        end
      end,
      custom_filter = function(buf)
        return vim.bo[buf].filetype ~= "NvimTree"
      end,
      close_command = function(tab)
        tabs.close_tab(tab)
      end,
      left_mouse_command = function(tab)
        vim.api.nvim_set_current_tabpage(tab)
      end,
      right_mouse_command = function() end,
      diagnostics = "nvim_lsp",
      separator_style = "slant",
      max_name_length = 60,
      show_buffer_close_icons = true,
      show_duplicate_prefix = false,
      always_show_bufferline = true,
      offsets = {
        { filetype = "NvimTree", text = "Explorer", text_align = "left", separator = true },
      },
    },
  }

  return options
end

return config
