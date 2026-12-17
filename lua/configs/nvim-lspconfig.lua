local function config()
  local lsp = vim.lsp

  -- Specify the config filenames to set up language servers (NOT the Mason package name)
  -- See available filenames: https://github.com/neovim/nvim-lspconfig/tree/master/lsp
  local servers = {
    "lua_ls",
    "rust_analyzer",
    "vtsls",
    -- "basedpyright",
  }

  -- Override the default configuration for specific language servers
  lsp.config("lua_ls", {
    settings = {
      Lua = {
        runtime = { version = "LuaJIT", pathStrict = true },
        workspace = {
          library = vim.list_extend(vim.api.nvim_get_runtime_file("lua", true), {
            "${3rd}/luv/library",
          }),
        },
      },
    },
  })
  local ts_settings = {
    updateImportsOnFileMove = { enabled = "always" },
    suggest = { completeFunctionCalls = true },
    preferences = { importModuleSpecifier = "non-relative" },
    inlayHints = {
      parameterNames = { enabled = "literals" },
      parameterTypes = { enabled = true },
      variableTypes = { enabled = false },
      propertyDeclarationTypes = { enabled = true },
      functionLikeReturnTypes = { enabled = true },
      enumMemberValues = { enabled = true },
    },
  }
  lsp.config("vtsls", {
    settings = {
      complete_function_calls = true,
      vtsls = {
        autoUseWorkspaceTsdk = true,
        enableMoveToFileCodeAction = true,
        experimental = { completion = { enableServerSideFuzzyMatch = true } },
      },
      typescript = vim.tbl_extend("force", ts_settings, { tsserver = { maxTsServerMemory = 8192 } }),
      javascript = ts_settings,
    },
  })
  -- lsp.config("basedpyright", {
  --   settings = {
  --     basedpyright = {
  --       analysis = {
  --         typeCheckingMode = "off",
  --       },
  --     },
  --   },
  -- })

  lsp.inlay_hint.enable(true)

  if next(servers) then
    lsp.enable(servers)
  end
end

return config
