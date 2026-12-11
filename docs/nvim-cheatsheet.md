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
| `,d` | Diagnostics across the project |
| `,s` | Symbols in this file |
| `,/` | Search lines in this buffer |
| `,r` | Reopen the last picker where you left it |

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
| `:PythonCheckers` | Which Python type checkers run for this buffer, and why. A `.python-checkers` file in the project root (globally git-ignored) overrides the choice: names separated by spaces, e.g. `zuban basedpyright`; the first owns hover and completion |

## Formatting

| Key | What |
|---|---|
| `<space>f` | Format the buffer now (Solidity: `forge fmt`, Lua: `stylua` with the project's `.stylua.toml`; both on this key only) |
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

## Tests (neotest where it has an adapter, vim-test elsewhere)

neotest (on trial) runs the tests of:

| Language | Where | Needs |
|---|---|---|
| Python | every Python buffer | pytest in the project's interpreter: the active venv, else a venv directory in the project root, else what pipenv / poetry / uv report, else `python3` |
| Go | every Go buffer | a `go.mod` or `go.work` above the file |
| Solidity | projects with a `foundry.toml` | tests in `*.t.sol`, in a contract that inherits from one named `...Test` (forge-std's `Test`) |
| JavaScript / TypeScript | projects whose `package.json` names `jest` or `vitest` | the runner installed in the project's `node_modules` |

There each test gets a pass / fail sign in the gutter, the failing line
carries the assertion message as a diagnostic, and failures are in the
quickfix list (`:copen`).

Everything else (Rust, Deno, ...) goes through vim-test: a terminal split,
with the runner picked from the project.

| Key | What |
|---|---|
| `,tn` | Test nearest to the cursor |
| `,tf` | Test this file |
| `,ts` | Test the whole suite |
| `,tl` | Rerun the last test, from any buffer |
| `,to` | neotest: full output of the test under the cursor, in a float |
| `,tt` | neotest: toggle the test tree (`r` runs, `o` shows output, `i` jumps to the test) |
| `,tx` | neotest: stop the running tests |
| `,td` | Python and Go: debug the test nearest to the cursor (set a breakpoint with `<space>db` first) |

## On trial

Things added to try out. Each is one line in the plugin list plus its block
in `init.lua`, if it doesn't stick.

| Key | What |
|---|---|
| (always on) | Statusline (lualine): mode, branch, changed lines, diagnostics, path, attached language servers, position |
| (always on) | Sticky context: the enclosing function / class header stays pinned at the top; `:TSContext toggle` switches it |
| (always on) | Scrollbar on the right edge (satellite) with marks for search hits, diagnostics and git hunks; `:SatelliteDisable` hides it |
| `gs` | switch.vim: cycle the word under the cursor through related ones (`true` / `false`, `&&` / `\|\|`, Lean tactics) |
| `-` | oil: open the current file's directory as a buffer |
| `,m` | Toggle Markdown rendering (headings, tables, code blocks drawn in place) |

In oil: `<CR>` opens, `-` goes up a level. Edit a line to rename, `dd` to
delete, `yy` / `p` to copy, type a new line to create. Nothing happens on
disk until `:w`, and it asks first.

## Surround (nvim-surround, on trial)

Add, change or delete the pair of characters around some text. `.` repeats.

| Key | What | Example |
|---|---|---|
| `ys` + motion + char | Add a pair around the motion | `ysiw)` on `hello` gives `(hello)` |
| `yss` + char | Add a pair around the whole line | `yss)` on `x + y` gives `(x + y)` |
| `S` + char (visual) | Add a pair around the selection | `S"` on `foo.bar` gives `"foo.bar"` |
| `cs` + old + new | Change the pair | `cs"'` on `"hello"` gives `'hello'` |
| `ds` + char | Delete the pair | `ds"` on `"hello"` gives `hello` |
| `ysiwf` then a name, `<CR>` | Wrap in a function call | `len` on `value` gives `len(value)` |
| `dsf` | Remove the function call | `len(value)` gives `value` |

A closing bracket (`)`, `]`, `}`) adds a tight pair; an opening one (`(`,
`[`, `{`) adds inner spaces, `( hello )`. `t` stands for an HTML tag, `f`
for a function call.

## Lean (lean.nvim)

The infoview (goals and messages for the cursor position) opens next to a
Lean file by itself. Press `\` and wait for the popup to see these keys.

| Key | What |
|---|---|
| `\i` | Toggle the infoview |
| `\<Tab>` | Jump into the infoview (`<C-w>p` to come back) |
| `\x` / `\c` | Pin the goal at the cursor / clear all pins |
| `\p` | Pause / resume infoview updates |
| `\dx` / `\dc` | Set / clear a diff pin (shows what changed against it) |
| `\dd` | Toggle auto-diff mode |
| `\s` | Accept the first suggestion in the infoview (`exact?`, `simp?`) |
| `\r` | Restart the Lean server for this file |
| `K` | Hover, with clickable types |
| `gs` | Cycle the word under the cursor: `simp` / `simp?`, `exact` / `refine`, ... (switch.vim, on trial) |
| `\a` | Search all abbreviations by name or by symbol; Enter inserts the symbol |
| `\\` | Show how to type the symbol under the cursor |
| `\l` | Search Loogle: asks for a query, lists results with a preview; Enter inserts the name |
| `:LeanLoogle Nat, _ + _` | The same with the query given up front |
| `:LeanBuild [targets]` | `lake build` at the project root, output in a split at the bottom (uses every core) |
| `:LeanFetchCache` | `lake exe cache get`: download Mathlib's prebuilt cache |

Unicode: in insert mode type `\` plus a name: `\to` gives `→`, `\and` `∧`,
`\forall` `∀`, `\alpha` `α`, `\<>` `⟨⟩` with the cursor inside. As you type,
the completion menu lists the matching names with their symbols:

| Key | What |
|---|---|
| space (or any key that can't continue the name) | Convert to the best match, as before |
| `<Tab>` / `<S-Tab>` | Roll through the listed symbols, like any completion |
| `<C-e>` | Close the menu; `<Tab>` then converts to the best match |

In files longer than the window, the scrollbar marks the part Lean is still
checking.

To stop lean.nvim taking `<Tab>` or Enter while an abbreviation is being
typed: `abbreviations = { mappings = { ['<Tab>'] = false } }` in
`vim.g.lean_config` (or `mappings = false` for neither).

The menu, `\a`, `\l`, the two project commands, that option, the scrollbar
marks and Tab-rolls-here come from my fork of lean.nvim
(`~/src/IvanAnishchuk/lean.nvim`; its README lists what it adds, and
`:help lean.blink`, `lean.loogle`, `lean.project`, `lean.satellite` cover the
Lua side).

## LaTeX (VimTeX + texlab)

The local leader is `\`. The engine comes from the file: put
`% !TEX program = xelatex` (or `lualatex`) in the first lines; pdflatex
otherwise. latexmk runs the engine and biber as often as needed.

| Key | What |
|---|---|
| `\ll` | Start / stop continuous compile (rebuilds on every save) |
| `\lv` | Open zathura at the cursor's spot; ctrl-click in zathura jumps back |
| `\le` | Compile errors in the quickfix list |
| `\lt` | Table of contents sidebar |
| `\lc` / `\lC` | Clean auxiliary files / also the PDF |
| `\lk` | Stop the compiler |
| `<space>f` | Format `.tex` and `.bib` with tex-fmt (never on save): 2-space indent, lines wrapped at 80 |

Text objects and edits (VimTeX):

| Key | What |
|---|---|
| `ie` / `ae` | Inside / around an environment (`die`, `vae`, ...) |
| `i$` / `a$` | Inside / around math |
| `ic` / `ac` | Inside / around a command |
| `cse` | Change the surrounding environment's name |
| `dse` / `dsc` / `ds$` | Delete the surrounding environment / command / math |
| `tse` | Toggle the star on an environment (`equation` / `equation*`) |
| `ts$` | Cycle inline / display math |
| `]]` (insert mode) | Close the current environment |
| `%` | Jump between `\begin` and `\end` |

texlab completes commands, `\ref` labels and `\cite` keys from the `.bib`
files, renames labels (`<space>rn`), and shows chktex warnings as diagnostics.

## Debugging (nvim-dap, on trial)

Set a breakpoint, then start. The panels (variables, stack, breakpoints,
console) open with the session and close when it ends.

| Key | What |
|---|---|
| `<space>db` | Toggle a breakpoint on this line |
| `<space>dc` | Start, or continue to the next breakpoint |
| `<space>dn` | Step over (next line) |
| `<space>di` / `<space>do` | Step into / out of a function |
| `<space>dh` | Run to the cursor line |
| `<space>de` | Evaluate the word under the cursor or the selection |
| `<space>du` | Toggle the panels |
| `<space>dq` | Stop the session |

What it needs per language:

| Language | Adapter | Notes |
|---|---|---|
| Python | `debugpy-adapter` (`dev-python/debugpy`, local overlay) | Runs the current file with the active venv, else `./.venv`, else `python3` |
| C, C++, Rust | `lldb-dap` (`llvm-core/lldb`) | Asks for the executable; build it with debug info first. Rust loads the toolchain's pretty-printers |
| Go | `dlv` (`dev-go/delve`) | Runs the current file, or tests the package |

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
| `:set nonumber` / `:set relativenumber` | Line numbers are on; hide them, or count from the cursor |
| `~/.config/nvim/local.lua` | Machine-private overrides, loaded last |
