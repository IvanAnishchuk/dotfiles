# Neovim cheatsheet

Keys that are new or changed since the December 2026 rework of
`config/nvim/init.lua`. Leader is `,`.

Forgot a key? Press `,` or `<Space>` (or `g`, `[`, `]`, `<C-w>`) and wait half
a second: a popup lists what can follow.

## Changed: relearn these

| Was | Now | What |
|---|---|---|
| `gr` | `grr` | References to the symbol under the cursor |
| `<C-x><C-o>` by request | menu opens as you type | `<Tab>` / `<S-Tab>` roll through the suggestions; keep typing to keep one (`<Tab>` is a normal tab when the menu is closed) |
| `<space>f` formatted via the language server | `<space>f` runs conform | Python: ruff fixes + format. Others: their formatter, or the language server |
| manual formatting | `:w` | Python, Rust and Go are formatted on save |
| `:PlugUpdate` | `:lua vim.pack.update()` | Upgrade plugins; `:write` accepts, `:quit` discards |
| `,` did nothing as leader | `,` is the leader | `,ct` (rebuild ctags) works again |

## Find things (fzf-lua)

| Key | What |
|---|---|
| `,f` | Open a file by name |
| `,g` | Grep the project as you type |
| `,b` | Switch to an open buffer |
| `,h` | Search the help |

Inside the picker: `<CR>` opens, `<C-v>` vertical split, `<C-s>` horizontal
split, `<C-t>` new tab, `<Esc>` closes, `<A-q>` sends the selection to the
quickfix list.

## Completion (blink.cmp)

The menu opens by itself after a word character. Nothing is selected until
you press `<Tab>`. Each suggestion is written into the line as you roll, so
there is no accept step: keep typing and it stays.

| Key | What |
|---|---|
| `<Tab>` / `<S-Tab>` | Next / previous suggestion |
| `<C-n>` / `<C-p>`, `<Down>` / `<Up>` | Same |
| `<C-e>` | Dismiss the menu and put back what you typed |
| `<C-y>` | Confirm explicitly (needed when an item also adds an import) |
| `<C-space>` | Open the menu, or toggle the documentation window |
| `<C-f>` / `<C-b>` | Scroll the documentation |
| `<Tab>` / `<S-Tab>` | With the menu closed, inside a snippet: next / previous placeholder |

## Code navigation (language servers)

| Key | What |
|---|---|
| `gd` | Go to definition |
| `gD` | Go to declaration |
| `gi` | Go to implementation |
| `grr` | References (built-in) |
| `<space>D` | Go to type definition |
| `K` | Hover documentation (built-in) |
| `<C-k>` | Signature help |
| `<space>rn` | Rename symbol (built-in twin: `grn`) |
| `<space>ca` | Code action (built-in twin: `gra`) |
| `gO` | Outline of the file's symbols (built-in) |
| `,i` | Toggle inlay hints (inferred types, parameter names) |

## Diagnostics

Error text now shows at the end of the line it belongs to.

| Key | What |
|---|---|
| `]d` / `[d` | Next / previous diagnostic (built-in) |
| `<space>e` | Full message in a floating window |
| `<space>q` | All diagnostics of the buffer in the location list |
| `:Neomake mypy` | Second opinion from mypy on the current Python file |

## Formatting

| Key | What |
|---|---|
| `<space>f` | Format the buffer now |
| `:w` | Formats Python, Rust and Go |
| `:let b:autoformat = v:false` | No format on save in this buffer |
| `:let g:autoformat = v:false` | No format on save anywhere, this session |

On save, Python gets the formatter only. `<space>f` also applies ruff's lint
fixes, which can delete unused imports.

## Git

| Key | What |
|---|---|
| `]c` / `[c` | Next / previous changed hunk (gitsigns) |
| `:Git` | fugitive, as before |

Gutter marks: added, changed and removed lines since the last commit.

## Plugins (vim.pack)

| Command | What |
|---|---|
| `:lua vim.pack.update()` | Fetch updates and show them; `:write` accepts, `:quit` discards |
| `:lua vim.pack.update(nil, { offline = true })` | List installed plugins and their revisions |
| `:lua vim.pack.del({ 'name' })` | Delete a plugin (after removing its line from `init.lua`) |
| `:TSUpdate` | Rebuild tree-sitter parsers (runs by itself after a plugin update) |

After an update, commit `config/nvim/nvim-pack-lock.json`. To undo one: check
the old lockfile out of git, restart, then
`:lua vim.pack.update(nil, { offline = true, target = 'lockfile' })`.

## Other

| Key | What |
|---|---|
| `:Coverage`, `:CoverageToggle`, `:CoverageSummary` | Coverage marks from an existing report |
| `:colorscheme tokyonight-night` | Darker variant (also `-storm`, `-moon`, `-day`) |
| `~/.config/nvim/local.lua` | Machine-private overrides, loaded last |
