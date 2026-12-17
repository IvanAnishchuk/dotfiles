-- Leader has to be set before any <Leader> mapping is defined (plugin/*.vim
-- files load after this file).
vim.g.mapleader = ','

-- Options. Everything not listed here is neovim's default.
vim.o.undofile = true      -- undo history survives closing the file
vim.o.ignorecase = true    -- case-insensitive search...
vim.o.smartcase = true     -- ...unless the pattern has a capital letter
vim.o.signcolumn = 'yes'   -- always there, so text doesn't shift when a diagnostic appears
-- Relative line numbers, with the real number on the cursor's line only
vim.o.number = true
vim.o.relativenumber = true
-- Crosshair on the cursor: its line and its column get a faint background
-- (the colours are set after the colorscheme, below)
vim.o.cursorline = true
vim.o.cursorcolumn = true
-- Indent with 4 spaces unless a filetype plugin says otherwise (make and go
-- keep their tabs through their ftplugins).
vim.o.expandtab = true
vim.o.shiftwidth = 4
vim.o.softtabstop = 4

-- Print the diagnostic message next to the line it belongs to (off by
-- default since 0.11; <space>e still opens the full text in a float).
vim.diagnostic.config({ virtual_text = true })

-- Plugins, managed by the built-in vim.pack (:help vim.pack).
--
-- Exact revisions are recorded in nvim-pack-lock.json next to this file,
-- which is tracked in the dotfiles repo. Nothing moves on its own:
--   upgrade everything:  :lua vim.pack.update()   then :write to accept,
--                                                  :quit to discard
--   undo a bad upgrade:  git checkout the old nvim-pack-lock.json, restart,
--                        :lua vim.pack.update(nil, { offline = true, target = 'lockfile' })
--   remove a plugin:     delete its line here, restart,
--                        :lua vim.pack.del({ 'name' })
local vim = vim
local gh = function(repo) return 'https://github.com/' .. repo end

vim.pack.add({
  -- git
  gh('tpope/vim-fugitive'),
  -- added / changed / removed line markers in the sign column
  gh('lewis6991/gitsigns.nvim'),
  -- build/lint (run on demand with :Neomake / :Neomake!, no automake)
  gh('neomake/neomake'),
  -- test
  gh('vim-test/vim-test'),
  -- on trial: test results in the buffer, for the languages that have an
  -- adapter below (needs plenary and nvim-nio, both listed here already)
  gh('nvim-neotest/neotest'),
  gh('nvim-neotest/neotest-python'),
  gh('fredrikaverpil/neotest-golang'),
  gh('llllvvuu/neotest-foundry'),
  gh('nvim-neotest/neotest-jest'),
  gh('marilari88/neotest-vitest'),
  -- coverage (plenary is also what neotest needs)
  gh('nvim-lua/plenary.nvim'),
  gh('andythigpen/nvim-coverage'),

  -- LSP
  gh('neovim/nvim-lspconfig'),
  -- for lua_ls only: the vim.* API and the installed plugins' modules
  gh('folke/lazydev.nvim'),
  -- completion; following release tags lets it fetch its prebuilt fuzzy matcher
  { src = gh('saghen/blink.cmp'), version = vim.version.range('1.x') },
  gh('stevearc/conform.nvim'),

  -- My fork of Julian/lean.nvim (clone: ~/src/IvanAnishchuk/lean.nvim). Its
  -- main is upstream main plus my topic branches; its README lists them. To
  -- pick up upstream changes, merge upstream/main into main there and push,
  -- then vim.pack.update({ 'lean.nvim' }).
  gh('IvanAnishchuk/lean.nvim'),

  -- colorscheme
  gh('folke/tokyonight.nvim'),
  -- statusline
  gh('nvim-lualine/lualine.nvim'),

  -- fuzzy picker for files, project grep, buffers and help
  gh('ibhagwan/fzf-lua'),
  -- popup listing the keys available after a prefix
  gh('nvim-mini/mini.clue'),

  -- on trial: edit a directory like a buffer (-), and draw Markdown
  -- headings / tables / code blocks in place (,m)
  gh('stevearc/oil.nvim'),
  gh('MeanderingProgrammer/render-markdown.nvim'),
  -- on trial: ys / cs / ds to add, change, delete surrounding pairs
  gh('kylechui/nvim-surround'),
  -- on trial: scrollbar with marks (search, diagnostics, git hunks), and gs
  -- to cycle related tokens (Lean definitions come from lean.nvim)
  gh('lewis6991/satellite.nvim'),
  gh('AndrewRadev/switch.vim'),
  -- LaTeX: compile, viewer, text objects (\l... keys)
  gh('lervag/vimtex'),
  -- on trial: debugger (<space>d...); dap-ui needs nvim-nio
  gh('mfussenegger/nvim-dap'),
  gh('nvim-neotest/nvim-nio'),
  gh('rcarriga/nvim-dap-ui'),

  -- tree-sitter parsers for syntax highlighting
  { src = gh('nvim-treesitter/nvim-treesitter'), version = 'main' },
  -- pins the enclosing function / class header to the top of the window
  gh('nvim-treesitter/nvim-treesitter-context'),

  -- feels a little strange lol
  --gh('github/copilot.vim'),

  -- D2 diagrams
  --gh('terrastruct/d2-vim'),
}, {
  -- Missing plugins install without a prompt, so the headless start in
  -- hooks/post-up cannot hang. What gets installed is what the lockfile says.
  confirm = false,
})


-- Language servers. Each name is a config shipped by nvim-lspconfig; the
-- server starts when a matching filetype is opened. Per-server settings go
-- in a vim.lsp.config('<name>', { ... }) call before the enable line.
-- Python: ruff always runs, for lint and formatting, next to every type
-- checker the project configures: zuban for mypy (mypy.ini, .mypy.ini, a
-- [mypy] section in setup.cfg, a [tool.mypy] or [tool.zuban] table in
-- pyproject.toml; zuban reads that configuration and reports what mypy
-- would), pyrefly for a pyrefly.toml or a [tool.pyrefly] table, basedpyright
-- (the pyright fork) for pyrightconfig.json or a [tool.pyright] /
-- [tool.basedpyright] table, ty for a ty.toml or a [tool.ty] table. A project
-- that configures none gets basedpyright. mypy itself stays on demand:
-- :Neomake mypy
-- A project that configures two checkers gets both, as its CI does. When
-- several run, the first of python_checker_order owns hover, completion,
-- definition, references and rename, and the others only report diagnostics
-- and offer code actions.
-- A file named .python-checkers in the project root overrides the detection:
-- the names of the checkers to start, separated by spaces, the first one
-- owning hover and the rest ("zuban basedpyright"). It is in the global git
-- ignore file, so it stays out of the project's history.
-- :PythonCheckers shows the choice for the current buffer.
-- Measured in ~/src/IvanAnishchuk/python-lsp-bench (report/CONCLUSIONS.md,
-- 2026-12-11): over the whole corpus a second checker adds at most 2 points
-- of recall and about 15 times the duplicate lines, so a second one is never
-- started unasked. The override file is for the two kinds of project where
-- basedpyright does add findings to a fast checker: numpy/pandas code (80 of
-- 96 defects against 68) and unannotated code (32 of 53 against 22). pyrefly
-- is only started where it is configured: with no config file it runs its
-- "basic" preset and finds a tenth of what the others do.
-- For basedpyright, 'standard' is plain pyright's level of strictness; its
-- own default flags far more. A project's pyproject.toml / pyrightconfig.json
-- overrides this.
-- One nested list = equal priority, so the nearest directory holding any of
-- these is the project root. The shipped configs rank them, and a stray
-- ~/Pipfile then outranks the repo's .git and makes the server scan the whole
-- home directory.
local python_root_markers = {
  {
    '.python-checkers', 'ty.toml', 'pyrefly.toml', 'pyrightconfig.json', 'mypy.ini', '.mypy.ini',
    'pyproject.toml', 'setup.py', 'setup.cfg', 'requirements.txt', 'Pipfile', '.git',
  },
}

-- Also the order of preference for hover and completion: zuban is the only
-- one with full completion marks in the bench and the fastest after an edit;
-- ty returns no completions when an identifier follows the cursor.
local python_checker_order = { 'zuban', 'pyrefly', 'basedpyright', 'ty' }

-- The checkers for a project root, the first one owning hover and the rest,
-- and where the choice came from.
local function python_checkers_at(root)
  if not root then
    return { 'basedpyright' }, 'no project root'
  end
  local function read(name)
    local file = io.open(root .. '/' .. name)
    if not file then
      return nil
    end
    local text = file:read('*a')
    file:close()
    return text
  end

  local override = read('.python-checkers')
  if override then
    local chosen, unknown = {}, {}
    for line in override:gmatch('[^\n]+') do
      for name in line:gsub('#.*', ''):gmatch('[%w_-]+') do
        if not vim.list_contains(python_checker_order, name) then
          unknown[#unknown + 1] = name
        elseif not vim.list_contains(chosen, name) then
          chosen[#chosen + 1] = name
        end
      end
    end
    if #unknown > 0 then
      vim.notify_once(
        ('%s/.python-checkers: unknown checker %s (known: %s)'):format(
          root, table.concat(unknown, ', '), table.concat(python_checker_order, ', ')),
        vim.log.levels.WARN)
    end
    if #chosen > 0 then
      return chosen, '.python-checkers'
    end
  end

  local pyproject = read('pyproject.toml') or ''
  local function has_table(tool)
    return pyproject:find('\n%[tool%.' .. tool .. '[%].]') ~= nil or pyproject:find('^%[tool%.' .. tool .. '[%].]') ~= nil
  end
  local function exists(name)
    return vim.uv.fs_stat(root .. '/' .. name) ~= nil
  end
  local configured = {
    zuban = exists('mypy.ini') or exists('.mypy.ini') or has_table('mypy') or has_table('zuban')
      or ('\n' .. (read('setup.cfg') or '')):find('\n%[mypy%]') ~= nil,
    pyrefly = exists('pyrefly.toml') or has_table('pyrefly'),
    basedpyright = exists('pyrightconfig.json') or has_table('pyright') or has_table('basedpyright'),
    ty = exists('ty.toml') or has_table('ty'),
  }
  local chosen = vim.tbl_filter(function(name)
    return configured[name]
  end, python_checker_order)
  if #chosen == 0 then
    return { 'basedpyright' }, 'no checker configured'
  end
  return chosen, 'project configuration'
end

local function python_checkers_for(bufnr)
  return python_checkers_at(vim.fs.root(bufnr, python_root_markers))
end

-- Start a Python checker on a buffer only if it is one of the project's.
local function python_root_dir(server)
  return function(bufnr, on_dir)
    if vim.list_contains(python_checkers_for(bufnr), server) then
      on_dir(vim.fs.root(bufnr, python_root_markers) or vim.fs.dirname(vim.api.nvim_buf_get_name(bufnr)))
    end
  end
end

-- What a checker keeps when another one owns hover and the rest.
local python_secondary_keeps = {
  textDocumentSync = true, diagnosticProvider = true, codeActionProvider = true,
  executeCommandProvider = true, positionEncoding = true, workspace = true,
}

vim.api.nvim_create_user_command('PythonCheckers', function()
  local chosen, source = python_checkers_for(0)
  vim.notify(('%s (%s); ruff always'):format(table.concat(chosen, ', '), source))
end, { desc = 'Show the Python type checkers chosen for this buffer' })

vim.lsp.config('basedpyright', {
  root_dir = python_root_dir('basedpyright'),
  settings = {
    basedpyright = { analysis = { typeCheckingMode = 'standard' } },
  },
})
-- mypy plugins (Django, DRF, pydantic) are loaded by mypy alone: zuban reads
-- the plugins line of a mypy config and ignores it without a message, and no
-- other server has them. For a project whose mypy config names plugins, the
-- real mypy runs through pylsp with pylsp-mypy, on save, and its diagnostics
-- replace zuban's (zuban keeps hover, completion and the rest). pylsp-mypy
-- runs the mypy it finds first on PATH, so pylsp itself can be the system
-- one, but mypy and its plugins must be in the project's .venv. Returns that
-- venv, or nil when the project is not such a project or pylsp is missing.
local mypy_owns_diagnostics = true -- false: show zuban's diagnostics as well
local function mypy_plugin_venv(root)
  if not root or vim.fn.executable('pylsp') == 0 then
    return nil
  end
  local venv = root .. '/.venv'
  if not vim.uv.fs_stat(venv .. '/bin/mypy') then
    return nil
  end
  for _, name in ipairs({ 'mypy.ini', '.mypy.ini', 'setup.cfg', 'pyproject.toml' }) do
    local file = io.open(root .. '/' .. name)
    if file then
      local text = '\n' .. file:read('*a')
      file:close()
      -- In setup.cfg and pyproject.toml the key must sit in mypy's own table.
      local section = text
      if name == 'setup.cfg' then
        section = text:match('\n%[mypy%](.-)\n%[') or text:match('\n%[mypy%](.*)')
      elseif name == 'pyproject.toml' then
        section = text:match('\n%[tool%.mypy%](.-)\n%[') or text:match('\n%[tool%.mypy%](.*)')
      end
      if section and section:find('\nplugins%s*=') then
        return venv
      end
    end
  end
  return nil
end

-- A checker that is not the project's first gives up everything but
-- diagnostics; zuban also gives those up where the real mypy reports them.
local function python_on_init(server)
  return function(client)
    if python_checkers_at(client.root_dir)[1] ~= server then
      for capability in pairs(client.server_capabilities) do
        if not python_secondary_keeps[capability] then
          client.server_capabilities[capability] = nil
        end
      end
    end
    if server == 'zuban' and mypy_owns_diagnostics and mypy_plugin_venv(client.root_dir) then
      client.server_capabilities.diagnosticProvider = nil
      client.handlers['textDocument/publishDiagnostics'] = function() end
    end
  end
end

vim.lsp.config('basedpyright', { on_init = python_on_init('basedpyright') })
vim.lsp.config('ty', { root_dir = python_root_dir('ty'), on_init = python_on_init('ty') })
vim.lsp.config('zuban', { root_dir = python_root_dir('zuban'), on_init = python_on_init('zuban') })
vim.lsp.config('pyrefly', { root_dir = python_root_dir('pyrefly'), on_init = python_on_init('pyrefly') })
local pylsp_off = { enabled = false }
vim.lsp.config('pylsp', {
  cmd = function(dispatchers, config)
    local venv = mypy_plugin_venv(config.root_dir)
    return vim.lsp.rpc.start({ 'pylsp' }, dispatchers, {
      cwd = config.root_dir,
      env = venv and { VIRTUAL_ENV = venv, PATH = venv .. '/bin:' .. vim.env.PATH } or nil,
    })
  end,
  root_dir = function(bufnr, on_dir)
    local root = vim.fs.root(bufnr, python_root_markers)
    if vim.list_contains(python_checkers_for(bufnr), 'zuban') and mypy_plugin_venv(root) then
      on_dir(root)
    end
  end,
  settings = {
    pylsp = {
      -- A bridge to mypy and nothing else: ruff lints, zuban does the rest.
      -- dmypy: 0.75 s per save against 1.5 s (first check 3.4 s), measured
      -- 2026-12-11 on the Django project of python-lsp-bench.
      plugins = {
        pylsp_mypy = { enabled = true, dmypy = true, live_mode = false, report_progress = true },
        pycodestyle = pylsp_off, pyflakes = pylsp_off, mccabe = pylsp_off, pylint = pylsp_off,
        flake8 = pylsp_off, autopep8 = pylsp_off, yapf = pylsp_off, pydocstyle = pylsp_off,
        rope_autoimport = pylsp_off, rope_completion = pylsp_off, preload = pylsp_off,
        jedi_completion = pylsp_off, jedi_hover = pylsp_off, jedi_definition = pylsp_off,
        jedi_references = pylsp_off, jedi_signature_help = pylsp_off, jedi_symbols = pylsp_off,
        jedi_rename = pylsp_off, jedi_type_definition = pylsp_off,
      },
    },
  },
})
vim.lsp.enable('pylsp')
vim.lsp.enable('basedpyright')
vim.lsp.enable('pyrefly')
vim.lsp.enable('ty')
vim.lsp.enable('zuban')
vim.lsp.enable('ruff')
vim.lsp.enable('marksman')
vim.lsp.enable('clangd')
vim.lsp.enable('rust_analyzer')
-- gopls and ts_ls only compute inlay hints when asked to; whether they are
-- shown is the <Leader>i toggle further down.
vim.lsp.config('gopls', {
  settings = {
    gopls = {
      hints = {
        assignVariableTypes = true,
        compositeLiteralFields = true,
        constantValues = true,
        functionTypeParameters = true,
        parameterNames = true,
        rangeVariableTypes = true,
      },
    },
  },
})
vim.lsp.enable('gopls')
vim.lsp.enable('bashls')  -- also runs shellcheck and reports its findings

-- Lua: two servers, one per project. emmylua_ls is the default (chosen for
-- speed: hover and completion in a millisecond or two, against 100-200 ms
-- for lua_ls). A project says which it is written for by its settings file:
-- the nearest of .emmyrc.json / .emmyrc.lua (emmylua_ls) or .luarc.json /
-- .luarc.jsonc (lua_ls) decides, and emmylua_ls wins a tie in one directory.
-- Careful with both files side by side: emmylua_ls reads .luarc.json too, and
-- its diagnostics.disable list replaces the one in .emmyrc.json.
local function lua_server_for(bufnr)
  local emmy = vim.fs.root(bufnr, { '.emmyrc.json', '.emmyrc.lua' })
  local luals = vim.fs.root(bufnr, { '.luarc.json', '.luarc.jsonc' })
  if luals and (not emmy or #luals > #emmy) then
    return 'lua_ls'
  end
  return 'emmylua_ls'
end

local lua_root_markers = {
  { '.emmyrc.json', '.emmyrc.lua', '.luarc.json', '.luarc.jsonc' },
  { '.luacheckrc', '.stylua.toml', 'stylua.toml', 'selene.toml', 'selene.yml' },
  { '.git' },
}

-- Start a Lua server on a buffer only if it is the one the project wants.
local function lua_root_dir(server)
  return function(bufnr, on_dir)
    if lua_server_for(bufnr) == server then
      on_dir(vim.fs.root(bufnr, lua_root_markers) or vim.fs.dirname(vim.api.nvim_buf_get_name(bufnr)))
    end
  end
end

-- The library for emmylua_ls: neovim's runtime, and the lua/ directory of
-- each installed plugin the project require()s. It has nothing like lazydev's
-- load-on-require, and reading every plugin costs seconds before the first
-- answer (7.7 s for all of them whole, 4.9 s for their lua/ directories, 1.4 s
-- for the runtime alone, measured on this file), so the project is searched
-- once with rg for the module names it requires. Without rg, or without a
-- project, every plugin is included. A plugin is always left out when the
-- project is that plugin's own source (my lean.nvim clone, say): seeing both
-- copies makes every class and field a "duplicate".
local function emmylua_library(root)
  local wanted
  if root and vim.fn.executable('rg') == 1 then
    local found = vim.system({
      'rg', '--no-config', '--no-filename', '--no-line-number', '--only-matching', '--glob', '*.lua',
      [[require\W{0,4}['"][A-Za-z0-9_-]+]], root,
    }, { text = true }):wait(3000)
    if found.code == 0 or found.code == 1 then
      wanted = {}
      for name in (found.stdout or ''):gmatch('([%w_-]+)\n') do
        wanted[name] = true
      end
    end
  end

  local library = { vim.env.VIMRUNTIME .. '/lua' }
  local plugins = vim.fn.glob(vim.fn.stdpath('data') .. '/site/pack/core/opt/*/lua', false, true)
  for _, dir in ipairs(plugins) do
    local plugin = vim.fs.basename(vim.fs.dirname(dir))
    local provides = wanted == nil
    if wanted then
      for entry in vim.fs.dir(dir) do
        if wanted[(entry:gsub('%.lua$', ''))] then
          provides = true
          break
        end
      end
    end
    if provides and not (root and plugin == vim.fs.basename(root)) then
      library[#library + 1] = dir
    end
  end
  return library
end

vim.lsp.config('emmylua_ls', {
  root_dir = lua_root_dir('emmylua_ls'),
  before_init = function(params, config)
    local folder = params.workspaceFolders and params.workspaceFolders[1]
    local root = folder and vim.uri_to_fname(folder.uri) or params.rootPath
    config.settings.emmylua.workspace.library = emmylua_library(root)
  end,
  settings = {
    emmylua = {
      runtime = { version = 'LuaJIT' },
      workspace = { library = {} },
    },
  },
})
vim.lsp.enable('emmylua_ls')

-- lua_ls (dev-util/lua-language-server), for projects with a .luarc.json.
-- lazydev gives it the vim.* API and, for each require() it sees, the plugin
-- that module comes from; it does nothing for emmylua_ls. Its lspconfig
-- integration is off because it replaces lua_ls's root_dir with its own,
-- which starts lua_ls in every Lua project, next to emmylua_ls.
require('lazydev').setup({ integrations = { lspconfig = false } })
vim.lsp.config('lua_ls', { root_dir = lua_root_dir('lua_ls') })
vim.lsp.enable('lua_ls')

local ts_inlay_hints = {
  includeInlayParameterNameHints = 'all',
  includeInlayFunctionParameterTypeHints = true,
  includeInlayVariableTypeHints = true,
  includeInlayPropertyDeclarationTypeHints = true,
  includeInlayFunctionLikeReturnTypeHints = true,
  includeInlayEnumMemberValueHints = true,
}
vim.lsp.config('ts_ls', {
  settings = {
    typescript = { inlayHints = ts_inlay_hints },
    javascript = { inlayHints = ts_inlay_hints },
  },
})
-- The home directory is never a project. Stray files there (a package.json
-- and package-lock.json from an npm install, say) are root markers to the
-- shipped configs, which rank them above .git, so without this any file under
-- ~ that has no nearer marker gets a server rooted at, and scanning, all of ~.
-- Such a file falls back to its repository, or to its own directory.
local function never_root_at_home(server)
  local shipped = vim.lsp.config[server]
  local shipped_root_dir, markers = shipped.root_dir, shipped.root_markers
  local home = vim.fs.normalize(vim.uv.os_homedir())
  vim.lsp.config(server, {
    root_dir = function(bufnr, on_dir)
      local function accept(dir)
        if dir and vim.fs.normalize(dir) == home then
          dir = vim.fs.root(bufnr, '.git')
          if not dir or vim.fs.normalize(dir) == home then
            dir = vim.fs.dirname(vim.api.nvim_buf_get_name(bufnr))
          end
        end
        on_dir(dir)
      end
      if shipped_root_dir then
        shipped_root_dir(bufnr, accept)
      else
        accept(markers and vim.fs.root(bufnr, markers))
      end
    end,
  })
end
for _, server in ipairs({ 'ts_ls', 'denols', 'eslint', 'html', 'cssls', 'tombi' }) do
  never_root_at_home(server)
end

vim.lsp.enable('ts_ls')   -- JavaScript and TypeScript
-- Deno projects (a deno.json, deno.jsonc or deno.lock nearer than any npm
-- lockfile) get deno's own server; ts_ls stays out of those by itself.
vim.lsp.enable('denols')
-- Only starts where an eslint configuration file is found.
vim.lsp.enable('eslint')

-- Data and markup. None of these formats on save; <space>f asks the server.
-- jsonls knows no schemas by itself (VS Code hands them over), so the common
-- ones are named here; it downloads them from the schema store when needed.
local function json_schema(name, ...)
  return { fileMatch = { ... }, url = 'https://json.schemastore.org/' .. name .. '.json' }
end
vim.lsp.config('jsonls', {
  settings = {
    json = {
      validate = { enable = true },
      schemas = {
        json_schema('package', 'package.json'),
        json_schema('tsconfig', 'tsconfig.json', 'tsconfig.*.json'),
        json_schema('jsconfig', 'jsconfig.json'),
        json_schema('pyrightconfig', 'pyrightconfig.json'),
        json_schema('eslintrc', '.eslintrc', '.eslintrc.json'),
        json_schema('prettierrc', '.prettierrc', '.prettierrc.json'),
        json_schema('deno', 'deno.json', 'deno.jsonc'),
      },
    },
  },
})
vim.lsp.enable('jsonls')
vim.lsp.enable('yamlls')
vim.lsp.enable('tombi')    -- TOML
-- The html server checks embedded <style> and <script> only when these two
-- settings are sent (html.validate alone does nothing; the shipped config
-- sends no settings, and then it reports nothing at all). It never checks the
-- markup itself: a mismatched tag is not flagged.
vim.lsp.config('html', {
  settings = {
    css = { validate = true },
    javascript = { validate = { enable = true } },
  },
})
vim.lsp.enable('html')
vim.lsp.enable('cssls')
vim.lsp.enable('lemminx')  -- XML
-- Dockerfiles, compose files and bake files. Neovim calls a compose file
-- plain yaml; the server (and yamlls, which also attaches) wants to be told.
vim.filetype.add({
  filename = {
    ['compose.yaml'] = 'yaml.docker-compose',
    ['compose.yml'] = 'yaml.docker-compose',
    ['docker-compose.yaml'] = 'yaml.docker-compose',
    ['docker-compose.yml'] = 'yaml.docker-compose',
  },
  pattern = {
    ['.*/compose%.[%w_-]+%.ya?ml'] = 'yaml.docker-compose',
    ['.*/docker%-compose%.[%w_-]+%.ya?ml'] = 'yaml.docker-compose',
    ['.*/docker%-bake%.hcl'] = 'hcl.docker-bake',
    ['.*/docker%-bake%.override%.hcl'] = 'hcl.docker-bake',
  },
})
vim.lsp.enable('docker_language_server')

-- Java. This jdtls only starts on Java 25 (exit code 13 on the system VM,
-- 21), so it gets the newest installed JDK to run on. That is the server's
-- own runtime; a project is still compiled for whatever version it declares.
-- The launcher runs plain `java`, Gentoo's java-config wrapper, and that
-- takes the VM from GENTOO_VM (JAVA_HOME does nothing here).
local jdks = vim.fn.glob('/usr/lib/jvm/openjdk-*', false, true)
table.sort(jdks, function(a, b)
  return (tonumber(a:match('(%d+)$')) or 0) > (tonumber(b:match('(%d+)$')) or 0)
end)
if jdks[1] then
  vim.lsp.config('jdtls', { cmd_env = { GENTOO_VM = vim.fs.basename(jdks[1]) } })
end
vim.lsp.enable('jdtls')
-- The shipped config starts 'intellij-server'; the package installs the same
-- launcher as kotlin-lsp.
vim.lsp.config('kotlin_lsp', { cmd = { 'kotlin-lsp', '--stdio' } })
vim.lsp.enable('kotlin_lsp')
vim.lsp.enable('perlls')
-- Zig (dev-zig/zls). A zls release works with the Zig release of the same
-- minor version only, and says so in a warning on every start otherwise.
-- dev-lang/zig-bin is slotted and plain `zig` may be another slot (0.15.2
-- next to zls 0.17.0 here), so hand zls the newest /usr/bin/zig-bin-X.Y.* of
-- its own X.Y. Looked up when the server starts, not at every neovim start.
vim.lsp.config('zls', {
  on_init = function(client)
    local version = vim.fn.system({ 'zls', '--version' })
    local minor = version:match('^(%d+%.%d+)%.')
    if not minor then return end
    local zigs = vim.fn.glob('/usr/bin/zig-bin-' .. minor .. '.*', false, true)
    table.sort(zigs, function(a, b)
      return (tonumber(a:match('(%d+)$')) or 0) > (tonumber(b:match('(%d+)$')) or 0)
    end)
    if zigs[1] then
      -- zls asks for its settings right after this, so it is in time
      client.settings = vim.tbl_deep_extend('force', client.settings or {}, { zls = { zig_exe_path = zigs[1] } })
    end
  end,
})
vim.lsp.enable('zls')

-- Solidity: Foundry ships its own language server. nvim-lspconfig has no
-- config for it, so define one here.
--
-- forge 1.8.6 answers a diagnostic pull that an edit has overtaken with
-- ServerCancelled and `"data": null`. Neovim (0.12.7, and master as of
-- 2026-12-09) tests `error.data == nil` before reading `retriggerRequest`, and
-- JSON null arrives as vim.NIL, so every such answer raised "attempt to index
-- vim.NIL" in vim/lsp/diagnostic.lua. Drop the null before any handler sees
-- it. This sits on the rpc object because the workspace-diagnostics handler
-- is a closure that a `handlers` entry cannot replace.
local function drop_null_error_data(client)
  local request = client.rpc.request
  client.rpc.request = function(method, params, callback, notify_reply_callback)
    return request(method, params, function(err, ...)
      if type(err) == 'table' and err.data == vim.NIL then
        err.data = nil
      end
      return callback(err, ...)
    end, notify_reply_callback)
  end
end
vim.lsp.config('forge_lsp', {
  cmd = { 'forge', 'lsp', '--stdio' },
  filetypes = { 'solidity' },
  root_markers = { 'foundry.toml', '.git' },
  on_init = drop_null_error_data,
})
vim.lsp.enable('forge_lsp')

-- LaTeX and BibTeX: texlab does completion (commands, \ref labels, \cite keys
-- from the .bib files), rename, outline, and runs chktex as diagnostics.
-- Compiling and the viewer are VimTeX's job (below), so no build settings here.
vim.lsp.config('texlab', {
  settings = { texlab = { chktex = { onOpenAndSave = true } } },
})
vim.lsp.enable('texlab')

-- VimTeX: \ll compiles continuously with latexmk, \lv jumps to the same spot
-- in zathura (and ctrl-click there jumps back), \lt table of contents, \le
-- errors, \lc clean. The engine comes from the file: put
--   % !TEX program = xelatex
-- in the first lines for xelatex or lualatex; pdflatex otherwise.
vim.g.vimtex_view_method = 'zathura'
-- K stays the language server's hover
vim.g.vimtex_mappings_disable = { n = { 'K' } }
-- 2-space indent for LaTeX, matching tex-fmt's default
vim.api.nvim_create_autocmd('FileType', {
  pattern = { 'tex', 'bib' },
  callback = function()
    vim.bo.shiftwidth = 2
    vim.bo.softtabstop = 2
  end,
})

require("conform").setup({
  formatters_by_ft = {
    -- <space>f only. stylua (dev-util/stylua from guru) reads the project's
    -- .stylua.toml / stylua.toml, and uses its own defaults without one.
    lua = { "stylua" },
    -- Conform will run multiple formatters sequentially
    -- lint fixes first, then the formatter ("ruff" alone is a deprecated
    -- alias for ruff_fix and does not format)
    python = { "ruff_fix", "ruff_format" },
    -- You can customize some of the format options for the filetype (:help conform.format)
    rust = { "rustfmt", lsp_format = "fallback" },
    go = { "gofmt" },
    -- <space>f only, not on save: not every Solidity project is forge-fmt clean
    solidity = { "forge_fmt" },
    -- <space>f only. tex-fmt (app-text/tex-fmt, local overlay) runs with its
    -- defaults: 2-space indent, and long lines wrapped at 80 columns. A
    -- project can override that with its own tex-fmt.toml.
    tex = { "tex-fmt" },
    bib = { "tex-fmt" },
    -- Conform will run the first available formatter
    --javascript = { "prettierd", "prettier", stop_after_first = true },
  },
  -- Format on :w, for Python, Rust and Go only. Python gets ruff_format alone
  -- here: ruff_fix also deletes unused imports, which is wrong halfway
  -- through an edit (<space>f still runs both). Returning nil skips it.
  -- Switch off with :let g:autoformat = v:false (everywhere) or
  -- :let b:autoformat = v:false (this buffer).
  format_on_save = function(bufnr)
    if vim.g.autoformat == false or vim.b[bufnr].autoformat == false then return nil end
    local ft = vim.bo[bufnr].filetype
    if ft == 'python' then
      return { formatters = { 'ruff_format' }, timeout_ms = 1000 }
    elseif ft == 'rust' or ft == 'go' then
      return { timeout_ms = 1000, lsp_format = 'fallback' }
    end
    return nil
  end,
})

-- Colorscheme. Plain 'tokyonight' is the moon variant; the others are
-- tokyonight-night (darkest), tokyonight-storm and tokyonight-day (light).
-- The cursor's line and column: the theme's own CursorLine is fairly strong,
-- and a column in that colour next to it is loud. Use the Normal background
-- moved a small step towards the text colour, whatever the theme (lighter on
-- a dark one, darker on a light one). `crosshair_strength` is that step:
-- 0 is invisible, 1 is the text colour.
local crosshair_strength = 0.05
local function set_crosshair_colours()
  local normal = vim.api.nvim_get_hl(0, { name = 'Normal', link = false })
  if not (normal.bg and normal.fg) then return end
  local function channel(shift)
    local bg = bit.band(bit.rshift(normal.bg, shift), 0xff)
    local fg = bit.band(bit.rshift(normal.fg, shift), 0xff)
    return math.floor(bg + (fg - bg) * crosshair_strength + 0.5)
  end
  local faint = bit.bor(bit.lshift(channel(16), 16), bit.lshift(channel(8), 8), channel(0))
  vim.api.nvim_set_hl(0, 'CursorLine', { bg = faint })
  vim.api.nvim_set_hl(0, 'CursorColumn', { bg = faint })
end
local crosshair_group = vim.api.nvim_create_augroup('crosshair', { clear = true })
vim.api.nvim_create_autocmd('ColorScheme', { group = crosshair_group, callback = set_crosshair_colours })
-- Only the window the cursor is in shows the crosshair, and only for file
-- buffers: pickers, the quickfix list, terminals and the like keep whatever
-- cursor line they set themselves and never get the column.
vim.api.nvim_create_autocmd({ 'WinEnter', 'BufWinEnter' }, {
  group = crosshair_group,
  callback = function()
    if vim.bo.buftype == '' then
      vim.wo.cursorline, vim.wo.cursorcolumn = true, true
    else
      vim.wo.cursorcolumn = false
    end
  end,
})
vim.api.nvim_create_autocmd('WinLeave', {
  group = crosshair_group,
  callback = function()
    if vim.bo.buftype == '' then
      vim.wo.cursorline, vim.wo.cursorcolumn = false, false
    end
  end,
})

vim.cmd.colorscheme('tokyonight')

-- Statusline: mode | git branch, changed lines, diagnostic counts | file path
-- ... active language servers, filetype | position. Colours follow the
-- colorscheme. Plain separators, so only the small icons need a Nerd Font.
vim.o.showmode = false  -- the statusline shows the mode already
require('lualine').setup({
  options = {
    theme = 'auto',
    component_separators = '|',
    section_separators = '',
  },
  sections = {
    lualine_a = { 'mode' },
    lualine_b = { 'branch', 'diff', 'diagnostics' },
    lualine_c = { { 'filename', path = 1 } },
    lualine_x = { 'lsp_status', 'filetype' },
    lualine_y = { 'progress' },
    lualine_z = { 'location' },
  },
})

-- Tree-sitter highlighting. Neovim ships parsers for C, Lua, Markdown and
-- Vimscript; nvim-treesitter builds the rest with cc and the tree-sitter CLI.
-- install() is a no-op for parsers that are already there, and compiles the
-- missing ones in the background. max_jobs matters: the plugin's own default
-- is 100 compiles at once, which is too much for this laptop.
-- No 'latex' parser on purpose: VimTeX's text objects and math detection
-- depend on its own syntax files, and it asks not to have tree-sitter
-- highlighting on for tex buffers.
local ts_langs = {
  'bash', 'bibtex', 'cpp', 'go', 'groovy', 'java', 'javascript', 'json', 'kotlin',
  'markdown_inline', 'python', 'rust', 'solidity', 'toml', 'tsx', 'typescript', 'xml',
  'yaml',
}
require('nvim-treesitter').install(ts_langs, { max_jobs = 2 })

-- Parsers have to match the plugin version, so rebuild the outdated ones
-- whenever vim.pack updates nvim-treesitter.
vim.api.nvim_create_autocmd('PackChanged', {
  callback = function(ev)
    if ev.data.spec.name == 'nvim-treesitter' and ev.data.kind == 'update' then
      require('nvim-treesitter').update(nil, { max_jobs = 2, summary = true })
    end
  end,
})

-- Turn highlighting on for every filetype that has a parser; the pcall makes
-- filetypes without one fall back to the regular syntax files.
vim.api.nvim_create_autocmd('FileType', {
  callback = function(ev) pcall(vim.treesitter.start, ev.buf) end,
})

-- Sticky context: when the header of the function or class you are in has
-- scrolled off, keep it pinned at the top of the window (3 lines at most).
-- :TSContext toggle switches it off and on.
require('treesitter-context').setup({ max_lines = 3 })

-- Completion. The menu opens as you type. <Tab>/<S-Tab> (or <C-n>/<C-p>,
-- or the arrows) roll through it, <C-e> dismisses, <C-space> opens the menu
-- or toggles the docs.
-- Solidity: forge lsp (1.8.6) completes the symbols in scope and the built-in
-- globals only, no keywords and no elementary types, and blink shows buffer
-- words only when the server returns nothing. This blink source supplies
-- both lists. It is defined through package.preload to keep the config in
-- one file.
package.preload['solidity_words'] = function()
  local kinds = require('blink.cmp.types').CompletionItemKind
  local items = {}
  local function add(kind, words)
    for _, word in ipairs(words) do
      items[#items + 1] = { label = word, kind = kind }
    end
  end
  add(kinds.Keyword, vim.split(
    'abstract anonymous as assembly break calldata catch constant constructor '
      .. 'continue contract delete do else emit enum error event external '
      .. 'fallback false for from function if immutable import indexed '
      .. 'interface internal is library mapping memory modifier new override '
      .. 'payable pragma private public pure receive return returns storage '
      .. 'struct super this transient true try type unchecked using view '
      .. 'virtual while wei gwei ether seconds minutes hours days weeks',
    ' '
  ))
  local types = { 'address', 'bool', 'string', 'bytes', 'uint', 'int' }
  for n = 1, 32 do
    vim.list_extend(types, { 'bytes' .. n, 'uint' .. n * 8, 'int' .. n * 8 })
  end
  add(kinds.Struct, types)

  local source = {}
  function source.new()
    return setmetatable({}, { __index = source })
  end
  function source.enabled()
    return vim.bo.filetype == 'solidity'
  end
  function source.get_completions(_, _, callback)
    -- A copy each time: blink writes its own fields into the items.
    callback({
      items = vim.deepcopy(items),
      is_incomplete_forward = false,
      is_incomplete_backward = false,
    })
    return function() end
  end
  return source
end

require('blink.cmp').setup({
  keymap = {
    preset = 'default',
    -- <Tab> / <S-Tab> roll through the suggestions (and still jump between
    -- snippet placeholders, or insert a normal tab, when the menu is closed)
    ['<Tab>'] = { 'select_next', 'snippet_forward', 'fallback' },
    ['<S-Tab>'] = { 'select_prev', 'snippet_backward', 'fallback' },
  },
  -- Nothing is highlighted until the first <Tab>, and the highlighted item
  -- is written into the buffer as you roll, so there is no separate accept
  -- step: just keep typing. <C-y> confirms explicitly (needed for items
  -- that do more than insert text, like auto-imports); <C-e> puts back
  -- what you had typed.
  completion = { list = { selection = { preselect = false, auto_insert = true } } },
  appearance = { nerd_font_variant = 'mono' },
  sources = {
    default = { 'lsp', 'path', 'snippets', 'buffer', 'lean_abbreviations', 'solidity_words' },
    providers = {
      solidity_words = { name = 'Solidity', module = 'solidity_words' },
      -- Lean unicode abbreviations: after "\", the menu lists the names that
      -- match and the symbol each gives. Only active in Lean buffers. Comes
      -- from my lean.nvim fork (lua/lean/blink.lua).
      lean_abbreviations = { name = 'Lean', module = 'lean.blink' },
    },
  },
  -- Uses the prebuilt Rust matcher that blink downloads for the release tag,
  -- and warns (then falls back to Lua) if it can't get one.
  fuzzy = { implementation = 'prefer_rust_with_warning' },
})

-- Picker (fzf-lua; needs the fzf binary, and uses rg for file lists and
-- grep, so both respect .gitignore). Type to narrow, <CR> opens, <C-v> /
-- <C-s> / <C-t> open in a vertical split / split / tab, <Esc> closes.
local fzf = require('fzf-lua')
fzf.setup({})
vim.keymap.set('n', '<Leader>f', fzf.files, { desc = 'Pick a file' })
vim.keymap.set('n', '<Leader>g', fzf.live_grep, { desc = 'Grep the project' })
vim.keymap.set('n', '<Leader>b', fzf.buffers, { desc = 'Pick an open buffer' })
vim.keymap.set('n', '<Leader>h', fzf.helptags, { desc = 'Search help' })
vim.keymap.set('n', '<Leader>d', fzf.diagnostics_workspace, { desc = 'Diagnostics in the project' })
vim.keymap.set('n', '<Leader>s', fzf.lsp_document_symbols, { desc = 'Symbols in this file' })
vim.keymap.set('n', '<Leader>/', fzf.blines, { desc = 'Search lines in this buffer' })
vim.keymap.set('n', '<Leader>r', fzf.resume, { desc = 'Reopen the last picker' })

-- Git change markers in the sign column. ]c / [c jump between changed hunks
-- (in a diff window they keep their built-in meaning).
local gitsigns = require('gitsigns')
gitsigns.setup()
vim.keymap.set('n', ']c', function()
  if vim.wo.diff then vim.cmd.normal({ ']c', bang = true }) else gitsigns.nav_hunk('next') end
end, { desc = 'Next git hunk' })
vim.keymap.set('n', '[c', function()
  if vim.wo.diff then vim.cmd.normal({ '[c', bang = true }) else gitsigns.nav_hunk('prev') end
end, { desc = 'Previous git hunk' })

-- On trial: oil.nvim. `-` opens the current file's directory as a buffer:
-- edit the lines to rename, dd to delete, yy/p to copy, type a new line to
-- create, then :w to apply (it asks before changing anything). <CR> opens,
-- `-` again goes up a level. netrw stays the default for `nvim somedir`.
require('oil').setup({ default_file_explorer = false })
vim.keymap.set('n', '-', '<Cmd>Oil<CR>', { desc = 'Open the parent directory (oil)' })

-- On trial: render-markdown.nvim. Off until toggled, so Markdown buffers
-- look exactly as before unless asked.
require('render-markdown').setup({ enabled = false })
vim.keymap.set('n', '<Leader>m', '<Cmd>RenderMarkdown toggle<CR>', { desc = 'Toggle Markdown rendering' })

-- On trial: debugging (nvim-dap + dap-ui). Set a breakpoint with <space>db,
-- start with <space>dc; the panels (variables, stack, breakpoints, console)
-- open when a session starts and close when it ends.
-- Adapters, none of them shipped by the plugin:
--   Python        debugpy-adapter  (dev-python/debugpy, from the local overlay)
--   C, C++, Rust  lldb-dap  (llvm-core/lldb)
--   Go            dlv dap  (dev-go/delve)
local dap, dapui = require('dap'), require('dapui')
dapui.setup()
dap.listeners.before.attach.dapui_config = function() dapui.open() end
dap.listeners.before.launch.dapui_config = function() dapui.open() end
dap.listeners.before.event_terminated.dapui_config = function() dapui.close() end
dap.listeners.before.event_exited.dapui_config = function() dapui.close() end

dap.adapters.python = {
  type = 'executable',
  command = 'debugpy-adapter',
  -- debugpy takes longer than nvim-dap's 4 seconds to answer when it starts
  -- pytest; without this nvim-dap warns "Debug adapter didn't respond" and
  -- then stops at the breakpoint anyway
  options = { initialize_timeout_sec = 20 },
}
dap.configurations.python = {
  {
    type = 'python',
    request = 'launch',
    name = 'Run this file',
    program = '${file}',
    console = 'integratedTerminal',
    -- the project's interpreter, so its packages are importable: an active
    -- venv first, then ./.venv, then whatever python3 is on $PATH
    pythonPath = function()
      local active = vim.env.VIRTUAL_ENV
      if active and vim.fn.executable(active .. '/bin/python') == 1 then
        return active .. '/bin/python'
      end
      local dotvenv = vim.fn.getcwd() .. '/.venv/bin/python'
      if vim.fn.executable(dotvenv) == 1 then
        return dotvenv
      end
      return vim.fn.exepath('python3')
    end,
  },
}

dap.adapters.lldb = { type = 'executable', command = 'lldb-dap', name = 'lldb' }
-- asks for the binary: build it with debug info first (-g, cargo build)
local function ask_executable()
  return vim.fn.input('Path to executable: ', vim.fn.getcwd() .. '/', 'file')
end
local lldb_launch = {
  {
    type = 'lldb',
    request = 'launch',
    name = 'Run an executable',
    program = ask_executable,
    cwd = '${workspaceFolder}',
  },
}
dap.configurations.c = lldb_launch
dap.configurations.cpp = lldb_launch
dap.configurations.rust = {
  {
    type = 'lldb',
    request = 'launch',
    name = 'Run an executable',
    program = ask_executable,
    cwd = '${workspaceFolder}',
    -- Load the active toolchain's pretty-printers (what rust-lldb does), so
    -- String, Vec, Option and friends show their contents.
    initCommands = function()
      local etc = vim.trim(vim.fn.system({ 'rustc', '--print', 'sysroot' })) .. '/lib/rustlib/etc/'
      local commands = {}
      if vim.fn.filereadable(etc .. 'lldb_lookup.py') == 1 then
        commands[#commands + 1] = 'command script import "' .. etc .. 'lldb_lookup.py"'
      end
      -- older toolchains keep the type registrations in a separate file
      if vim.fn.filereadable(etc .. 'lldb_commands') == 1 then
        commands[#commands + 1] = 'command source "' .. etc .. 'lldb_commands"'
      end
      return commands
    end,
  },
}

dap.adapters.delve = {
  type = 'server',
  port = '${port}',
  executable = { command = 'dlv', args = { 'dap', '-l', '127.0.0.1:${port}' } },
  -- compiling the test binary takes longer than nvim-dap's 4 seconds; see
  -- the same option on the python adapter
  options = { initialize_timeout_sec = 20 },
}
dap.configurations.go = {
  { type = 'delve', request = 'launch', name = 'Run this file', program = '${file}' },
  { type = 'delve', request = 'launch', name = 'Test this package', mode = 'test', program = './${relativeFileDirname}' },
}

vim.keymap.set('n', '<space>db', dap.toggle_breakpoint, { desc = 'Toggle breakpoint' })
vim.keymap.set('n', '<space>dc', dap.continue, { desc = 'Start / continue' })
vim.keymap.set('n', '<space>dn', dap.step_over, { desc = 'Step over (next line)' })
vim.keymap.set('n', '<space>di', dap.step_into, { desc = 'Step into' })
vim.keymap.set('n', '<space>do', dap.step_out, { desc = 'Step out' })
vim.keymap.set('n', '<space>dh', dap.run_to_cursor, { desc = 'Run to here' })
vim.keymap.set('n', '<space>dq', dap.terminate, { desc = 'Stop the session' })
vim.keymap.set('n', '<space>du', dapui.toggle, { desc = 'Toggle the debug panels' })
vim.keymap.set({ 'n', 'v' }, '<space>de', dapui.eval, { desc = 'Evaluate under cursor / selection' })

-- Tests (vim-test). Runs in a terminal split inside neovim, so the output
-- stays visible and scrollable; it picks the runner from the project
-- (pytest, go test, cargo test, forge test, ...).
vim.g['test#strategy'] = 'neovim'

-- On trial: neotest where an adapter covers the project (see the table
-- below). It reads the results per test, so a pass or a failure is a sign
-- next to the test, the failing line gets the assertion message as a
-- diagnostic, and failures land in the quickfix list. Everything else keeps
-- vim-test under the same keys (Rust too: neotest-rust is archived). To cover
-- another language, add its adapter to setup() and its filetype to the table.
-- neotest-python finds the interpreter itself: the active venv, a venv
-- directory in the project root, then pipenv / poetry / uv, then python3.
local test_home = vim.fs.normalize(vim.uv.os_homedir())

-- jest and vitest are per project: true when a package.json between the file
-- and ~ (the nearest one, or a monorepo's root) names one of them.
local function uses_jest_or_vitest(path)
  local found = vim.fs.find('package.json', {
    upward = true, path = vim.fs.dirname(path), stop = test_home, limit = math.huge,
  })
  for _, package_json in ipairs(found) do
    local ok, lines = pcall(vim.fn.readfile, package_json)
    local text = ok and table.concat(lines, '\n') or ''
    if text:find('"vitest"', 1, true) or text:find('"jest"', 1, true) then
      return true
    end
  end
  return false
end

-- filetype -> true, or a function of the file's path saying whether the
-- project is one neotest has an adapter for
local neotest_filetypes = {
  python = true,
  go = true,
  solidity = function(path) return vim.fs.root(path, 'foundry.toml') ~= nil end,
  javascript = uses_jest_or_vitest,
  javascriptreact = uses_jest_or_vitest,
  typescript = uses_jest_or_vitest,
  typescriptreact = uses_jest_or_vitest,
}
-- the adapters that can run a test under the debugger set up above
local neotest_debug_filetypes = { python = true, go = true }

local function wants_neotest()
  local want = neotest_filetypes[vim.bo.filetype]
  if type(want) == 'function' then
    return want(vim.api.nvim_buf_get_name(0))
  end
  return want == true
end

-- neotest scans each adapter's root for test files. The other adapters
-- return no root without their marker file (and neotest's own lookup never
-- goes up as far as ~), but neotest-golang falls back to the directory
-- itself, so without a go.mod it would walk whatever neovim was started in,
-- ~ and ~/.cache included. Only a directory inside a Go module or workspace
-- is a root here.
local function go_module_only(adapter)
  local shipped_root = adapter.root
  adapter.root = function(dir)
    if vim.fs.root(dir, { 'go.mod', 'go.work' }) then
      return shipped_root(dir)
    end
    return nil
  end
  return adapter
end

local neotest_loaded = false
local function neotest()
  local nt = require('neotest')
  if not neotest_loaded then
    -- set up on first use: nothing is loaded or scanned until a test key
    nt.setup({
      adapters = {
        require('neotest-python')({ dap = { justMyCode = false } }),
        go_module_only(require('neotest-golang')({
          -- the delve adapter defined above, not nvim-dap-go; a function,
          -- because the adapter appends the test's arguments to the table
          dap_mode = 'manual',
          dap_manual_config = function()
            return { type = 'delve', request = 'launch', name = 'Debug test', mode = 'test' }
          end,
        })),
        require('neotest-foundry'),
        require('neotest-jest')({}),
        require('neotest-vitest'),
      },
    })
    neotest_loaded = true
  end
  return nt
end

local last_test_runner = 'vim-test'
---@param with_neotest fun(nt: table) what to do where neotest has an adapter
---@param vim_test_cmd string the vim-test command for everything else
local function run_tests(with_neotest, vim_test_cmd)
  return function()
    if wants_neotest() then
      last_test_runner = 'neotest'
      with_neotest(neotest())
    else
      last_test_runner = 'vim-test'
      vim.cmd(vim_test_cmd)
    end
  end
end

vim.keymap.set('n', '<Leader>tn', run_tests(function(nt) nt.run.run() end, 'TestNearest'),
  { desc = 'Test nearest to the cursor' })
vim.keymap.set('n', '<Leader>tf', run_tests(function(nt) nt.run.run(vim.fn.expand('%:p')) end, 'TestFile'),
  { desc = 'Test this file' })
vim.keymap.set('n', '<Leader>ts', run_tests(function(nt) nt.run.run(vim.fn.getcwd()) end, 'TestSuite'),
  { desc = 'Test the whole suite' })
vim.keymap.set('n', '<Leader>tl', function()
  -- whichever runner ran last, from any buffer
  if last_test_runner == 'neotest' then
    neotest().run.run_last()
  else
    vim.cmd('TestLast')
  end
end, { desc = 'Rerun the last test' })
vim.keymap.set('n', '<Leader>to', function() neotest().output.open({ enter = true }) end,
  { desc = 'Output of the test under the cursor' })
vim.keymap.set('n', '<Leader>tt', function() neotest().summary.toggle() end,
  { desc = 'Toggle the test tree' })
vim.keymap.set('n', '<Leader>tx', function() neotest().run.stop() end,
  { desc = 'Stop the running tests' })
vim.keymap.set('n', '<Leader>td', function()
  if neotest_debug_filetypes[vim.bo.filetype] and wants_neotest() then
    last_test_runner = 'neotest'
    neotest().run.run({ strategy = 'dap' })
  else
    vim.notify('Debugging a test is set up for Python and Go only', vim.log.levels.WARN)
  end
end, { desc = 'Debug the test nearest to the cursor' })

-- Coverage gutter marks. setup() is what creates :Coverage, :CoverageToggle
-- and :CoverageSummary; they read an existing report (.coverage, lcov.info).
require('coverage').setup()


-- lean

-- lean.setup{} was removed upstream (lean.nvim ca4393d, 2026-10-04); the
-- plugin reads this global when it loads.
vim.g.lean_config = { mappings = true }

-- On trial: satellite.nvim, a scrollbar on the right edge with marks for the
-- cursor, search hits, diagnostics and git hunks, in every buffer.
-- :SatelliteDisable switches it off for the session.
-- In Lean it also marks the part of the file the server is still checking:
-- that handler comes with lean.nvim and has to be registered before setup().
-- (Upstream's copy is broken against current satellite.nvim; the fork's
-- fix-satellite-handler branch repairs it.)
require('lean.satellite')
require('satellite').setup({})

-- On trial: switch.vim. gs on a word cycles it through related ones; in Lean
-- (definitions from lean.nvim) simp -> simp?, exact -> refine, and so on.

-- Global mappings.
-- See `:help vim.diagnostic.*` for documentation on any of the below functions
-- ([d / ]d are built-in defaults since 0.11.)
vim.keymap.set('n', '<space>e', vim.diagnostic.open_float, { desc = 'Show diagnostic under cursor' })
vim.keymap.set('n', '<space>q', vim.diagnostic.setloclist, { desc = 'Diagnostics to location list' })

-- Inlay hints: inferred types and parameter names drawn inline by the
-- language server. Off until toggled.
vim.keymap.set('n', '<Leader>i', function()
  vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled())
end, { desc = 'Toggle inlay hints' })

-- Mouse selection to PRIMARY (*): neovim lacks Vim's clipboard=autoselect,
-- so copy the visual selection on button release without leaving Visual mode
-- or clobbering the unnamed register.
local function copy_visual_to_primary()
  local mode = vim.fn.mode()
  if mode == 'v' or mode == 'V' or mode == '\22' then
    local lines = vim.fn.getregion(vim.fn.getpos('v'), vim.fn.getpos('.'), { type = mode })
    vim.fn.setreg('*', lines, mode)
  end
end

for _, key in ipairs({ '<LeftRelease>', '<2-LeftRelease>', '<3-LeftRelease>', '<4-LeftRelease>' }) do
  vim.keymap.set('x', key, function()
    vim.schedule(copy_visual_to_primary)
    return key
  end, { expr = true, desc = 'Copy mouse selection to primary selection' })
end

-- Use LspAttach autocommand to only map the following keys
-- after the language server attaches to the current buffer
vim.api.nvim_create_autocmd('LspAttach', {
  group = vim.api.nvim_create_augroup('UserLspConfig', {}),
  callback = function(ev)
    -- Buffer local mappings.
    -- See `:help vim.lsp.*` for documentation on any of the below functions
    -- (omnifunc and K = hover are set by neovim itself on attach.)
    -- The descriptions are what the mini.clue popup shows.
    local function map(mode, lhs, rhs, desc)
      vim.keymap.set(mode, lhs, rhs, { buffer = ev.buf, desc = desc })
    end
    map('n', 'gD', vim.lsp.buf.declaration, 'Go to declaration')
    map('n', 'gd', vim.lsp.buf.definition, 'Go to definition')
    map('n', 'gi', vim.lsp.buf.implementation, 'Go to implementation')
    map('n', '<C-k>', vim.lsp.buf.signature_help, 'Signature help')
    map('n', '<space>wa', vim.lsp.buf.add_workspace_folder, 'Add workspace folder')
    map('n', '<space>wr', vim.lsp.buf.remove_workspace_folder, 'Remove workspace folder')
    map('n', '<space>wl', function()
      print(vim.inspect(vim.lsp.buf.list_workspace_folders()))
    end, 'List workspace folders')
    map('n', '<space>D', vim.lsp.buf.type_definition, 'Go to type definition')
    map('n', '<space>rn', vim.lsp.buf.rename, 'Rename symbol')
    map({ 'n', 'v' }, '<space>ca', vim.lsp.buf.code_action, 'Code action')
    -- References are on neovim's built-in grr. A bare gr mapping used to
    -- live here, but it is a prefix of the built-in grn / gra / grr / gri /
    -- grt, so it either waited out 'timeoutlen' or (with nowait) hid them.
    map('n', '<space>f', function()
      -- conform runs formatters_by_ft, and falls back to the language
      -- server's formatter for filetypes that have none configured
      require("conform").format({ bufnr = ev.buf, async = true, lsp_format = "fallback" })
    end, 'Format buffer')
  end,
})

-- Key hints: after <Leader>, <Space>, g, [ or ] (and <C-w>), wait half a
-- second and a popup lists the keys that can follow, with the descriptions
-- given to the mappings above. Typing straight through never shows it.
local miniclue = require('mini.clue')
miniclue.setup({
  triggers = {
    { mode = { 'n', 'x' }, keys = '<Leader>' },
    { mode = { 'n', 'x' }, keys = '<Space>' },
    -- the local leader: Lean (infoview) and LaTeX (\l...) keys
    { mode = 'n', keys = '<LocalLeader>' },
    { mode = { 'n', 'x' }, keys = 'g' },
    { mode = 'n', keys = '[' },
    { mode = 'n', keys = ']' },
    { mode = 'n', keys = '<C-w>' },
  },
  clues = {
    miniclue.gen_clues.g(),
    miniclue.gen_clues.square_brackets(),
    miniclue.gen_clues.windows(),
    { mode = 'n', keys = '<Space>w', desc = '+workspace folders' },
    { mode = 'n', keys = '<Space>c', desc = '+code action' },
    { mode = 'n', keys = '<Space>r', desc = '+rename' },
    { mode = 'n', keys = '<Leader>c', desc = '+ctags' },
    { mode = 'n', keys = '<Leader>t', desc = '+test' },
    { mode = 'n', keys = '<Space>d', desc = '+debug' },
    { mode = 'n', keys = '<Leader>ct', desc = 'Rebuild ctags' },
  },
  window = { delay = 500 },
})

-- Machine-private overrides, kept outside this repo (e.g. in
-- ~/dotfiles-local as config/nvim/local.lua). Loaded last, so it can change
-- anything set above. Plugins added there with vim.pack.add() are written to
-- the shared lockfile too, so prefer keeping plugins in this file.
local local_config = vim.fn.stdpath('config') .. '/local.lua'
if vim.uv.fs_stat(local_config) then
  dofile(local_config)
end
