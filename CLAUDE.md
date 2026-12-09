# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this repo is

Personal dotfiles, forked and rewritten from thoughtbot/dotfiles. Optimized for **bash + neovim** (zsh and ruby tooling were purged). Managed with [rcm](https://github.com/thoughtbot/rcm), not a bespoke install script — almost every change ultimately works by creating a symlink from `$HOME` into this repo.

## Installing / updating after edits

```
# first time only
env RCRC=$HOME/dotfiles/rcrc rcup
# subsequently (after editing any file here, or pulling)
rcup
```

`rcrc` sets `DOTFILES_DIRS="$HOME/dotfiles-local $HOME/dotfiles"`, so a sibling repo at `~/dotfiles-local` takes precedence over anything here. When adding or renaming a file, run `rcup` to (re)create the symlink — editing in place doesn't need it because `$HOME/.foo` is already a symlink into this repo.

`hooks/post-up` runs automatically after `rcup`: it touches `~/.psqlrc.local`, starts nvim headless once so `vim.pack` installs any missing plugins, and refreshes the font cache.

## Layout conventions that matter

- **Top-level files** (`bashrc`, `aliases`, `profile`, `inputrc`, `tmux.conf`, …) become `~/.bashrc`, `~/.aliases`, etc. via rcm. Don't add a leading dot.
- **`config/`** maps to `~/.config/` (e.g. `config/nvim/init.vim` → `~/.config/nvim/init.vim`). Prefer putting new XDG-style config here rather than at the top level.
- **`bin/`** becomes `~/.bin`, which `bashrc` prepends to `PATH`. New personal scripts go here.
- **`host-<name>/`** are rcm tag directories for host-specific files (e.g. `host-yoga/bashrc.host` gets sourced by `bashrc` via `~/.bashrc.host`). Tags are enabled per host via rcm; don't put machine-specific state anywhere else.
- **`hooks/`** contains rcm lifecycle hooks (`post-up` is the important one).
- **`themes/`** is a bundle of XFCE themes, not code — leave alone unless explicitly asked.
- **`gnupg/`**, `config/systemd/user/` — installed configs for gpg-agent / systemd user services. `bashrc` expects gpg-agent to provide the SSH agent socket (`SSH_AUTH_SOCK=$(gpgconf --list-dirs agent-ssh-socket)`).

## Local-override pattern

Every major config file sources a `.local` sibling if present, so machine-private settings live **outside** this repo (typically in `~/dotfiles-local`). When adding a new config, follow the same pattern rather than hardcoding host-specific values:

- `~/.aliases.local` (from `aliases`)
- `~/.bashrc.local`, `~/.bashrc.host` (from `bashrc`)
- `~/.config/nvim/local.lua` (loaded last by `init.lua`)
- `~/.config/git/config.local` (included via `[include]` in `config/git/config`)
- `~/.git_template.local/hooks/*` (sourced by each hook in `config/git_template/hooks/`)

## Neovim

The whole config is one file, `config/nvim/init.lua` (the old `init.vim` / `plugins.vim` are gone). Plugins are managed by neovim's built-in **`vim.pack`** (needs 0.12+); the `vim.pack.add({...})` list is at the top of `init.lua`. Exact revisions are pinned in `config/nvim/nvim-pack-lock.json`, which is tracked here and symlinked to `~/.config/nvim/` — neovim rewrites it in place, so a plugin change shows up as a diff in this repo and should be committed. Starting nvim (or `rcup`, whose post-up hook does a headless start) installs anything missing at the locked revision and never upgrades. Upgrade with `:lua vim.pack.update()` (`:write` accepts, `:quit` discards); undo one by checking out the old lockfile and running `:lua vim.pack.update(nil, { offline = true, target = 'lockfile' })`. Removing a plugin takes its line out of `init.lua` plus `:lua vim.pack.del({ 'name' })`.

Leader is `,`. Language servers are turned on with `vim.lsp.enable(...)` (configs come from nvim-lspconfig; Solidity uses a local `forge lsp` config). Python: the type checker is picked per project by `python_checker_for` in `init.lua`: ty when the project has a `ty.toml` or a `[tool.ty]` table and no pyright configuration, basedpyright (in `standard` mode) otherwise; ruff runs next to either, and mypy (no language server) stays on demand through `:Neomake mypy`. Formatting goes through conform.nvim: `<space>f` on demand, and on save for Python, Rust and Go only (`g:autoformat = v:false` turns that off). Completion is blink.cmp: `<Tab>` / `<S-Tab>` roll through the suggestions and insert as they go; Tab does not "accept" (the user tried that and disliked it). fzf-lua (needs the `fzf` binary) is on `,f` (files), `,g` (grep), `,b` (buffers), `,h` (help), `,d` (project diagnostics), `,s` (file symbols), `,/` (buffer lines), `,r` (resume); `,i` toggles inlay hints; gitsigns uses `]c` / `[c`; vim-test is on `,tn` / `,tf` / `,ts` / `,tl`. Solidity formats with `forge fmt` on `<space>f` only. Lua: the server is picked per project by `lua_server_for` in `init.lua`: the nearest `.emmyrc.json` / `.emmyrc.lua` means `emmylua_ls`, the nearest `.luarc.json` / `.luarc.jsonc` means `lua_ls` (with lazydev.nvim, whose `lspconfig` integration stays off: it overrides `root_dir` and starts `lua_ls` in every Lua project), `emmylua_ls` wins when both sit in one directory and is the default with neither (the user chose it for latency: hover and completion in 0-30 ms against 30-230 ms, measured 2026-12-09). Never let both attach to one buffer. `emmylua_ls` has no load-on-require, so its library is neovim's runtime plus the `lua/` directory of each installed plugin the project `require()`s (found with one `rg` run at start; reading every plugin whole took 7.7 s before the first answer, the runtime alone 1.4 s), minus the plugin whose own source is the project (both copies at once make every class a "duplicate"). It is much stricter than `lua_ls` about nil. Settings trap in emmylua_ls 0.25.1: it also reads `.luarc.json`, and when that file has a `diagnostics.disable` list, the list in `.emmyrc.json` is dropped (other keys merge), and there is no "off" severity; a project with only `.emmyrc.json` is fine. `stylua` on `<space>f` only; `luacheck` and `selene` are installed but not wired into the editor. LaTeX: texlab (`app-text/texlab` from guru; completion, labels, chktex diagnostics) plus VimTeX (needs neovim 0.12.4+; `\ll` compile with latexmk, `\lv` zathura with SyncTeX, text objects), `tex-fmt` (`app-text/tex-fmt`, the user's overlay; chosen over latexindent) on `<space>f` only, with its defaults (2 spaces, wrap at 80); tex and bib buffers use `shiftwidth=2`. Don't add the `latex` tree-sitter parser: VimTeX depends on its own syntax and warns when tree-sitter highlights tex buffers (`bibtex` is fine). On trial (remove freely if the user drops them): lualine statusline, nvim-treesitter-context, oil.nvim on `-` (netrw stays the default explorer), render-markdown.nvim off until `,m`, nvim-surround (`ys` / `cs` / `ds`, chosen over mini.surround because that one shadows the built-in `s`), nvim-dap with dap-ui on `<space>d…` (adapters: `lldb-dap` for C/C++/Rust — the user wants lldb, not gdb — `dlv` for Go, `debugpy-adapter` for Python), satellite.nvim scrollbar, switch.vim on `gs` (Lean definitions come from lean.nvim). lean.nvim is installed from the user's fork, `IvanAnishchuk/lean.nvim`, its default branch `main` (clone at `~/src/IvanAnishchuk/lean.nvim`, `upstream` remote = Julian/lean.nvim). The fork's `main` is `upstream/main` plus seven topic branches merged with merge commits (its README has the credits, the reasons and the list; its help file is regenerated with `just docs`, which needs `vimcats`): `fix-satellite-handler` (upstream's satellite progress handler errors against current satellite.nvim), `blink-abbreviations` (`lua/lean/blink.lua`, the blink.cmp source for unicode abbreviations, plus Tab rolling through that menu), `abbreviation-picker` (`\a`), `abbreviation-mappings-option` (`abbreviations.mappings`, to unbind Tab / Enter), `fzf-loogle` (`:LeanLoogle`, `\l`) `project-commands` (`:LeanBuild`, `:LeanFetchCache`) and `type-hygiene` (the fork is checked with `emmylua_ls` only and reports nothing on `lua/`; upstream's `.luarc.json` is deleted on purpose, `Element.text(str)` is now `Element.plain(str)`; this branch starts from the fork's `main`, and new code should keep the count at zero). Keep code changes on topic branches from `upstream/main`, merged into `main`, so each can go upstream as its own pull request; none has been opened, and opening one is the user's call. Its specs run with `TEST_SEQUENTIAL=1 just retest [spec files]` in the clone, with the toolchain the fixtures pin (`spec/fixtures/projects/*/lean-toolchain`, which upstream bumps about monthly together with the Mathlib revision of the `WithWidgets` fixture) and with the fixtures built: after a bump, `elan toolchain install` the new version and run the two `lake build` lines of the justfile's `_rebuild-test-fixtures` under `LEAN_NUM_THREADS=2 nice -n19` (Lake has no jobs flag; about 430 Mathlib modules compile from source because `lake exe cache get` refuses the fixture's dependency pins). Never override `ELAN_TOOLCHAIN` and never skip the fixture build: that produced 15 false failures (docstring text differs between Lean versions, imports "out of date"). With both in place the suite passes whole (924 specs); 30-second timeouts under machine load are noise, re-run those files alone. `pkill` the `lake serve` processes a run leaves behind. Inside the spec runner the global `assert` is luassert's and returns extra values, so plugin code must not `return assert(x)` or put an `assert` last in a table constructor or argument list: bind it to a local first. Telescope was declined; Loogle goes through fzf-lua, the only picker. Debug adapters and other tools come from portage (the user's local overlay when the main tree lacks them); don't install them with `uv tool`, pip or similar. `docs/nvim-cheatsheet.md` lists the keys; update it whenever a mapping changes. References are on the built-in `grr` — don't map a bare `gr`, it collides with neovim's `gr*` defaults. mini.clue pops up the available keys after a prefix, so give new mappings a `desc`. Neomake is installed for on-demand `:Neomake` / `:Neomake!` only.

rust-analyzer needs the `rust-analyzer` and `rust-src` USE flags on the active Rust package (`dev-lang/rust-bin` here); the `rust-analyzer` on `$PATH` is a rustup shim that fails without them.

Tree-sitter parsers beyond the bundled ones are built by nvim-treesitter from the `ts_langs` list in `init.lua`. Keep `max_jobs = 2` on its `install`/`update` calls: the plugin's default is 100 parallel compiles. The completion icons need a Nerd Font (`media-fonts/symbols-nerd-font` on Gentoo).

## Git template

`config/git/config` sets `init.templatedir = ~/.config/git_template`, so every `git init` / `git clone` installs the hooks in `config/git_template/hooks/`. They exist mainly to auto-regenerate **ctags** in the background on checkout/commit/merge/rewrite, and to source a `~/.git_template.local/hooks/<name>` override if present. Don't put project-specific logic in them.

Commits are `gpgsign = true` by default — keep this in mind when working on a machine without a configured signing key (override in `~/.config/git/config.local`).

Useful custom aliases defined here: `git prunebranches` (delete merged branches authored by you), `git up` / `git pur` (pull --rebase), `git pf` (push --force-with-lease), `git unpull` (reset to previous HEAD).

## `archive/`

Retired material that rcm ignores: old host configs, the XFCE themes bundle, and `archive/repo/`, the remains of the pipenv-based Python CLI installer (a deprecated `sync.sh` and a `freeze.txt` snapshot; its Pipfiles were removed). Nothing under `archive/` is installed or run. See `archive/README.md`. Don't add a `Pipfile`, `requirements*.txt` or lockfile with pinned versions anywhere in this repo unless it is really used: GitHub raises Dependabot alerts for them.

## When editing

- Prefer the local-override pattern over host-specific branching inside these files.
- Paths in configs assume rcm has already symlinked things into `$HOME` — write them as `~/.config/…` (the final location), not `~/dotfiles/config/…`.
- If you add a new top-level file, remember it will become `~/.<name>` after `rcup`.
