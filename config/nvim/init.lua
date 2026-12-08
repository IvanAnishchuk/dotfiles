-- Leader has to be set before any <Leader> mapping is defined (plugin/*.vim
-- files load after this file).
vim.g.mapleader = ','

-- Plug
local vim = vim
local Plug = vim.fn['plug#']

vim.call('plug#begin')

--call plug#begin(stdpath('data') . '/plugged')

-- git
Plug('tpope/vim-fugitive')
-- build/lint (run on demand with :Neomake / :Neomake!, no automake)
Plug('neomake/neomake')
-- test
Plug('vim-test/vim-test')
-- coverage
Plug('nvim-lua/plenary.nvim')
Plug('andythigpen/nvim-coverage')

-- LSP
Plug('neovim/nvim-lspconfig')
Plug('onsails/lspkind.nvim')
Plug('stevearc/conform.nvim')

Plug('Julian/lean.nvim')

-- feels a little strange lol
--Plug('github/copilot.vim')

-- D2 diagrams
-- Plug('terrastruct/d2-vim')

vim.call('plug#end')


-- Setup language servers.
--vim.lsp.config('ruff', {
--  init_options = {
--    settings = {
--      -- Ruff language server settings go here
--
--     -- Command and arguments to start the server.
--      --cmd = { 'ruff' },
--    }
--  }
--})
--vim.lsp.config('ty', {
--  settings = {
--    ty = {
--      -- ty language server settings go here
--      -- Command and arguments to start the server.
--      --cmd = { 'ty' },
--    }
--  }
--})

vim.lsp.enable('ty')
vim.lsp.enable('ruff')
vim.lsp.enable('marksman')
vim.lsp.enable('clangd')
vim.lsp.enable('rust_analyzer')

require("conform").setup({
  formatters_by_ft = {
    --lua = { "stylua" },
    -- Conform will run multiple formatters sequentially
    -- lint fixes first, then the formatter ("ruff" alone is a deprecated
    -- alias for ruff_fix and does not format)
    python = { "ruff_fix", "ruff_format" },
    -- You can customize some of the format options for the filetype (:help conform.format)
    rust = { "rustfmt", lsp_format = "fallback" },
    -- Conform will run the first available formatter
    --javascript = { "prettierd", "prettier", stop_after_first = true },
  },
})

require('lspkind').init({
    -- DEPRECATED (use mode instead): enables text annotations
    --
    -- default: true
    -- with_text = true,

    -- defines how annotations are shown
    -- default: symbol
    -- options: 'text', 'text_symbol', 'symbol_text', 'symbol'
    mode = 'symbol_text',

    -- default symbol map
    -- can be either 'default' (requires nerd-fonts font) or
    -- 'codicons' for codicon preset (requires vscode-codicons font)
    --
    -- default: 'default'
    preset = 'codicons',

    -- override preset symbols
    --
    -- default: {}
    symbol_map = {
      Text = "󰉿",
      Method = "󰆧",
      Function = "󰊕",
      Constructor = "",
      Field = "󰜢",
      Variable = "󰀫",
      Class = "󰠱",
      Interface = "",
      Module = "",
      Property = "󰜢",
      Unit = "󰑭",
      Value = "󰎠",
      Enum = "",
      Keyword = "󰌋",
      Snippet = "",
      Color = "󰏘",
      File = "󰈙",
      Reference = "󰈇",
      Folder = "󰉋",
      EnumMember = "",
      Constant = "󰏿",
      Struct = "󰙅",
      Event = "",
      Operator = "󰆕",
      TypeParameter = "",
    },
})


-- lean

-- lean.setup{} was removed upstream (lean.nvim ca4393d, 2026-10-04); the
-- plugin reads this global when it loads.
vim.g.lean_config = { mappings = true }

-- Global mappings.
-- See `:help vim.diagnostic.*` for documentation on any of the below functions
-- ([d / ]d are built-in defaults since 0.11.)
vim.keymap.set('n', '<space>e', vim.diagnostic.open_float)
vim.keymap.set('n', '<space>q', vim.diagnostic.setloclist)

-- Use LspAttach autocommand to only map the following keys
-- after the language server attaches to the current buffer
vim.api.nvim_create_autocmd('LspAttach', {
  group = vim.api.nvim_create_augroup('UserLspConfig', {}),
  callback = function(ev)
    -- Buffer local mappings.
    -- See `:help vim.lsp.*` for documentation on any of the below functions
    -- (omnifunc and K = hover are set by neovim itself on attach.)
    local opts = { buffer = ev.buf }
    vim.keymap.set('n', 'gD', vim.lsp.buf.declaration, opts)
    vim.keymap.set('n', 'gd', vim.lsp.buf.definition, opts)
    vim.keymap.set('n', 'gi', vim.lsp.buf.implementation, opts)
    vim.keymap.set('n', '<C-k>', vim.lsp.buf.signature_help, opts)
    vim.keymap.set('n', '<space>wa', vim.lsp.buf.add_workspace_folder, opts)
    vim.keymap.set('n', '<space>wr', vim.lsp.buf.remove_workspace_folder, opts)
    vim.keymap.set('n', '<space>wl', function()
      print(vim.inspect(vim.lsp.buf.list_workspace_folders()))
    end, opts)
    vim.keymap.set('n', '<space>D', vim.lsp.buf.type_definition, opts)
    vim.keymap.set('n', '<space>rn', vim.lsp.buf.rename, opts)
    vim.keymap.set({ 'n', 'v' }, '<space>ca', vim.lsp.buf.code_action, opts)
    vim.keymap.set('n', 'gr', vim.lsp.buf.references, opts)
    vim.keymap.set('n', '<space>f', function()
      -- conform runs formatters_by_ft, and falls back to the language
      -- server's formatter for filetypes that have none configured
      require("conform").format({ bufnr = ev.buf, async = true, lsp_format = "fallback" })
    end, opts)
  end,
})
