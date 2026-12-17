local M = {}

local api = vim.api

local KIND_ORDER = {
  "Module",
  "Namespace",
  "Package",
  "Class",
  "Struct",
  "Interface",
  "Enum",
  "TypeParameter",
  "Constructor",
  "Function",
  "Method",
  "Constant",
  "Variable",
  "Field",
  "Property",
  "EnumMember",
  "Event",
  "Operator",
  "Key",
  "Object",
  "Array",
  "String",
  "Number",
  "Boolean",
  "Null",
  "File",
}
local KIND_RANK = {}
for i, kind in ipairs(KIND_ORDER) do
  KIND_RANK[kind] = i
end

-- Same glyphs as the blink.cmp completion menu, plus the LSP kinds it omits.
local KIND_ICONS = {
  Module = "󰅩",
  Namespace = "󰌗",
  Package = "󰏗",
  Class = "󱡠",
  Struct = "󱡠",
  Interface = "󱡠",
  Enum = "󰦨",
  TypeParameter = "󰬛",
  Constructor = "󰒓",
  Function = "󰊕",
  Method = "󰊕",
  Constant = "󰏿",
  Variable = "󰆦",
  Field = "󰜢",
  Property = "󰖷",
  EnumMember = "󰦨",
  Event = "󱐋",
  Operator = "󰪚",
  Key = "󰌋",
  Object = "󰅩",
  Array = "󰅪",
  String = "󰉿",
  Number = "󰎠",
  Boolean = "󰨙",
  Null = "󰟢",
  File = "󰈔",
}

-- Captures from nvim-treesitter `locals.scm`.
local TS_KINDS = {
  ["local.definition.namespace"] = "Namespace",
  ["local.definition.type"] = "Class",
  ["local.definition.enum"] = "Enum",
  ["local.definition.function"] = "Function",
  ["local.definition.method"] = "Method",
  ["local.definition.macro"] = "Function",
  ["local.definition.constant"] = "Constant",
  ["local.definition.field"] = "Field",
}

local function sort(items)
  table.sort(items, function(a, b)
    local ra, rb = KIND_RANK[a.kind] or math.huge, KIND_RANK[b.kind] or math.huge
    if ra ~= rb then
      return ra < rb
    end
    local na, nb = a.name:lower(), b.name:lower()
    if na ~= nb then
      return na < nb
    end
    return a.lnum < b.lnum
  end)
  return items
end

local SK = vim.lsp.protocol.SymbolKind
local CALLABLE = { [SK.Function] = true, [SK.Method] = true, [SK.Constructor] = true }

-- lua_ls reports `if`/`for`/`else` blocks as Package, and call expressions and
-- anonymous functions with a detail that starts with "->".
local function lua_ls_noise(sym)
  return sym.kind == SK.Package or vim.startswith(sym.detail or "", "->")
end

local function flatten(symbols, in_callable, in_noise, client_name, out)
  for _, sym in ipairs(symbols) do
    local noise = in_noise or (client_name == "lua_ls" and lua_ls_noise(sym))
    local keep = not noise
      and (not in_callable or CALLABLE[sym.kind] or sym.kind == SK.Class or sym.kind == SK.Struct)
    if keep then
      local copy = vim.deepcopy(sym)
      copy.children = nil
      table.insert(out, copy)
    end
    if sym.children then
      flatten(sym.children, in_callable or CALLABLE[sym.kind], noise, client_name, out)
    end
  end
  return out
end

local function from_lsp(result, bufnr, client)
  if result[1] and not result[1].location then
    result = flatten(result, false, false, client.name, {})
  end
  local items = {}
  for _, item in ipairs(vim.lsp.util.symbols_to_items(result, bufnr, client.offset_encoding)) do
    table.insert(items, {
      kind = item.kind,
      name = item.text:gsub("^%[.-%] ", ""),
      filename = item.filename,
      lnum = item.lnum,
      col = item.col,
    })
  end
  return items
end

local function from_treesitter(bufnr)
  local ok, parser = pcall(vim.treesitter.get_parser, bufnr)
  if not ok or not parser then
    return nil
  end
  local query = vim.treesitter.query.get(parser:lang(), "locals")
  if not query then
    return nil
  end
  local filename = api.nvim_buf_get_name(bufnr)
  local items, seen = {}, {}
  local root = parser:parse()[1]:root()
  for id, node in query:iter_captures(root, bufnr) do
    local kind = TS_KINDS[query.captures[id]]
    if kind then
      local row, col = node:start()
      local key = row .. ":" .. col
      if not seen[key] then
        seen[key] = true
        table.insert(items, {
          kind = kind,
          name = vim.treesitter.get_node_text(node, bufnr),
          filename = filename,
          lnum = row + 1,
          col = col + 1,
        })
      end
    end
  end
  return items
end

local function show(items, source)
  local pickers = require("telescope.pickers")
  local finders = require("telescope.finders")
  local conf = require("telescope.config").values
  local displayer = require("telescope.pickers.entry_display").create({
    separator = " ",
    items = { { width = 2 }, { remaining = true }, { width = 6, right_justify = true } },
  })

  pickers
    .new({}, {
      prompt_title = "Symbols (" .. source .. ")",
      finder = finders.new_table({
        results = sort(items),
        entry_maker = function(item)
          return {
            value = item,
            ordinal = item.kind .. " " .. item.name,
            display = function()
              return displayer({
                { KIND_ICONS[item.kind] or "?", "TelescopeResults" .. item.kind },
                item.name,
                { tostring(item.lnum), "TelescopeResultsLineNr" },
              })
            end,
            filename = item.filename,
            lnum = item.lnum,
            col = item.col,
          }
        end,
      }),
      sorter = conf.generic_sorter({}),
      previewer = conf.qflist_previewer({}),
      attach_mappings = require("picker_open").attach,
    })
    :find()
end

function M.open()
  require("lazy").load({ plugins = { "telescope.nvim" } })
  local bufnr = api.nvim_get_current_buf()
  local client = vim.lsp.get_clients({ bufnr = bufnr, method = "textDocument/documentSymbol" })[1]

  local function fallback()
    local items = from_treesitter(bufnr)
    if not items or #items == 0 then
      vim.notify("No symbols: no LSP client or treesitter locals query for this buffer", vim.log.levels.WARN)
      return
    end
    show(items, "treesitter")
  end

  if not client then
    return fallback()
  end

  local params = { textDocument = vim.lsp.util.make_text_document_params(bufnr) }
  client:request("textDocument/documentSymbol", params, function(err, result)
    vim.schedule(function()
      if err or not result or vim.tbl_isempty(result) then
        return fallback()
      end
      show(from_lsp(result, bufnr, client), "LSP")
    end)
  end, bufnr)
end

return M
