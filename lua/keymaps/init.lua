local map = vim.keymap.set

-- edit/selection
map("n", "<leader>>", "v>", { desc = "Indent the Line" })
map("x", "<leader>>", ">gv", { desc = "Indent the Block" })
map("n", "<leader><", "v<", { desc = "Dedent the Line" })
map("x", "<leader><", "<gv", { desc = "Dedent the Block" })
map("n", "<A-j>", "<cmd>move .+1<CR>", { desc = "Move Up the Line" })
map("x", "<A-j>", ":move '>+1<CR>gv", { silent = true, desc = "Move Up the Block" })
map("n", "<A-k>", "<cmd>move .-2<CR>", { desc = "Move Down the Line" })
map("x", "<A-k>", ":move '<-2<CR>gv", { silent = true, desc = "Move Down the Block" })
map("n", "<A-a>", "ggVG", { desc = "Select All" })
map("x", "<C-h>", 'y:%s/<C-r>"/', { desc = "Replace Selection" })

-- window
map("n", "<C-h>", "<C-w>h", { desc = "Window Switch Left" })
map("n", "<C-l>", "<C-w>l", { desc = "Window Switch Right" })
map("n", "<C-j>", "<C-w>j", { desc = "Window Switch Down" })
map("n", "<C-k>", "<C-w>k", { desc = "Window Switch Up" })
map("n", "<leader>wh", "<C-w>h", { desc = "Window Switch Left" })
map("n", "<leader>wl", "<C-w>l", { desc = "Window Switch Right" })
map("n", "<leader>wj", "<C-w>j", { desc = "Window Switch Down" })
map("n", "<leader>wk", "<C-w>k", { desc = "Window Switch Up" })
map("n", "<A-Up>", "<C-w>+", { desc = "Window Increase Height" })
map("n", "<A-Down>", "<C-w>-", { desc = "Window Decrease Height" })
map("n", "<A-Right>", "<C-w>>", { desc = "Window Increase Width" })
map("n", "<A-Left>", "<C-w><", { desc = "Window Decrease Width" })

-- buffer operation
map("n", "<C-n>", "<cmd>tabnew<CR>", { desc = "Tab Page New" })
map("n", "<leader>tn", "<cmd>tabnew<CR>", { desc = "Tab Page New" })
map("n", "th", "<cmd>tabprevious<CR>", { desc = "Tab Page Previous" })
map("n", "tl", "<cmd>tabnext<CR>", { desc = "Tab Page Next" })
map("n", "<leader>tw", function()
  require("tabs").close_win()
end, { desc = "Window Close (Closes Tab Page When Last)" })
map({ "n", "x" }, "<C-s>", function()
  local api = vim.api
  if api.nvim_buf_get_name(0) == "" then
    local keys = api.nvim_replace_termcodes("<Esc>:w ", true, false, true)
    api.nvim_feedkeys(keys, "n", false)
  else
    vim.cmd.update()
  end
end, { desc = "Buffer Save" })

map("n", "<leader>x", function()
  require("buffer_split").from_current()
end, { desc = "Buffer Split With Open Buffer" })
vim.api.nvim_create_user_command("Q", function()
  require("sessions").save()
  vim.cmd("qall!")
end, { desc = "Save Session, Quit All Without Saving Files" })

-- terminal
map("t", "<Esc>", "<C-\\><C-n><Plug>(TermEsc)", { desc = "Terminal Switch to Normal Mode" })
map("n", "<Plug>(TermEsc)<Esc>", "i<Esc>", { desc = "Terminal Send Esc" })
map("n", "<A-i>", "<cmd>terminal<CR><cmd>startinsert<CR>", { desc = "Terminal Open" })

-- option
map("n", "<Esc>", "<cmd>nohlsearch<CR>", { desc = "Highlight Clear" })
map("n", "<leader>cw", function()
  local wo = vim.wo
  wo.wrap = not wo.wrap
  vim.notify("wrap: " .. (wo.wrap and "on" or "off"))
end, { desc = "Wrap Toggle" })

-- LSP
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

-- plugins
require("keymaps.conform")
require("keymaps.nvim-dap")
require("keymaps.nvim-dap-view")
