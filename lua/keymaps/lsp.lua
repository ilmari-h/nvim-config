local map = vim.keymap.set

map("n", "<leader>d", function()
  vim.diagnostic.open_float({ scope = "line" })
end, { desc = "LSP Show Line Diagnostics" })
vim.api.nvim_create_autocmd("LspAttach", {
  callback = function(args)
    local function hover()
      vim.lsp.buf.hover({ border = "rounded" })
    end
    map("n", "K", hover, { buffer = args.buf, desc = "LSP Hover Documentation" })
    map("n", "<leader>K", hover, { buffer = args.buf, desc = "LSP Hover Documentation" })
    map("n", "<leader>gr", function()
      require("telescope.builtin").lsp_references()
    end, { buffer = args.buf, desc = "LSP References (Telescope)" })
    local function jump_or_pick(lsp_fn, picker)
      return function()
        lsp_fn({
          on_list = function(list)
            if #list.items == 1 then
              local item = list.items[1]
              vim.cmd("normal! m'")
              require("tabs").open(item.filename, { pos = { item.lnum, item.col } })
            elseif #list.items > 1 then
              require("telescope.builtin")[picker]()
            end
          end,
        })
      end
    end
    map(
      "n",
      "<leader>gd",
      jump_or_pick(vim.lsp.buf.definition, "lsp_definitions"),
      { buffer = args.buf, desc = "LSP Definition (Tab Page Aware)" }
    )
    map(
      "n",
      "<leader>gi",
      jump_or_pick(vim.lsp.buf.implementation, "lsp_implementations"),
      { buffer = args.buf, desc = "LSP Implementation (Tab Page Aware)" }
    )
    map("n", "<leader>gc", function()
      require("telescope.builtin").lsp_incoming_calls()
    end, { buffer = args.buf, desc = "LSP Incoming Calls (Telescope)" })
  end,
})
map("n", "<leader>wa", vim.lsp.buf.add_workspace_folder, { desc = "LSP Add Workspace Folder" })
map("n", "<leader>wr", vim.lsp.buf.remove_workspace_folder, { desc = "LSP Remove Workspace Folder" })
map("n", "<leader>wL", function()
  vim.print(vim.inspect(vim.lsp.buf.list_workspace_folders()))
end, { desc = "LSP Show Workspace Folder List" })
map("n", "<leader>qf", vim.diagnostic.setloclist, { desc = "LSP Open Diagnostic Quickfix list" })
map("n", "<leader>ci", function()
  local inlay_hint = vim.lsp.inlay_hint
  local is_enabled = inlay_hint.is_enabled()
  vim.notify("inlay hint: " .. (is_enabled and "off" or "on"))
  inlay_hint.enable(not is_enabled)
end, { desc = "LSP Toggle Inlay Hint" })
