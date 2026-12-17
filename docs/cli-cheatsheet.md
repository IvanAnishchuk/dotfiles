# CLI cheatsheet

Quick reminder of keys, flags and defaults added in the December 2026 CLI pass
(`bashrc`, `inputrc`, `aliases`, `tmux.conf`, `config/git/config`,
`config/ripgrep/config`, `psqlrc`, `ssh/config`, `config/gh/config.yml`,
`config/glab-cli/aliases.yml`).

## Shell and readline (`bashrc`, `inputrc`)

Bash runs in vi mode. The cursor shows the mode: bar in insert, block in normal
(reset to block before each command runs).

| Key / feature | What |
|---|---|
| `Tab` / `Shift-Tab` | Complete common prefix, then cycle forward / backward through matches (case-insensitive; `-` and `_` match each other) |
| `Up` / `Down` (or `k` / `j` in normal) | Prefix search through history for what you already typed |
| `Ctrl-S` | Forward incremental history search (`stty -ixon` frees it) |
| `Alt-.` | Insert the last argument of the previous command (repeat to walk back) |
| `Ctrl-X Ctrl-E` | Edit the current command line in nvim (works from insert mode) |
| `Ctrl-A` / `Ctrl-E` / `Ctrl-W` / `Ctrl-L` | Line start, line end, delete word, clear screen (in insert mode) |
| `Space` | Expand history expressions (`!!`, `!$`) inline before running (`magic-space`) |
| `**` | Recursive glob (`globstar`); directory name alone runs `cd` (`autocd`) |
| `[N]` in prompt | Last command's exit code, shown only when non-zero; git status is in `(...)` |

History flushes after every prompt (`100k` in memory and on disk) and skips
trivial noise (`ls`, `ll`, `la`, `lh`, `pwd`, `bg`, `fg`, `exit`, `clear`,
`history`) and space-prefixed commands.

## fzf (shell bindings)

Opens as an inline 40% dropdown in the terminal's ANSI palette (so it follows
Ghostty's TokyoNight Day / Moon switch).

| Key | What |
|---|---|
| `Ctrl-T` | Pick a file (via `rg`, includes dotfiles except `.git/`) with a right-hand preview |
| `Alt-C` | `cd` into a picked directory, with a `tree` preview |
| `Ctrl-R` | Fuzzy-search command history |
| `**<Tab>` | Fuzzy path / process / host completion for the current word |

Inside `fzf`: `Ctrl-/` toggles the preview window. Inside `Ctrl-R`: `Ctrl-Y`
copies the selected command to the Wayland clipboard and closes, `Ctrl-R`
toggles relevance vs chronological order, `Shift-Delete` removes an entry.

## tmux (`tmux.conf`)

Prefix is `Ctrl-B` or `Ctrl-S`. Truecolor, undercurl, extended keys, OSC 52
clipboard, mouse scroll/resize and cursor-shape changes pass through to Ghostty
(hold `Shift` while dragging to let Ghostty select natively).

| Key (after prefix) | What |
|---|---|
| `\|` / `-` (or `%` / `"`) | Vertical / horizontal split in the current pane's directory |
| `c` | New window in the current pane's directory |
| `h` / `j` / `k` / `l` | Move between panes |
| `H` / `J` / `K` / `L` | Resize pane by 5 cells (repeatable) |
| `Ctrl-H` / `Ctrl-L` | Previous / next window (repeatable) |
| `f` | Fuzzy-switch sessions in a popup |
| `r` | Reload `~/.tmux.conf` |
| `[` | Copy mode: `v` starts selection, `Ctrl-V` toggles block selection, `y` yanks to the system clipboard |

## Git (`config/git/config`)

What happens by itself now:

| Behavior | Setting |
|---|---|
| Cleaner diffs and moved-line colors | `diff.algorithm = histogram`, `diff.colorMoved = plain`, `diff.mnemonicPrefix = true` |
| 3-way conflict markers (includes common base) | `merge.conflictStyle = zdiff3` |
| Remembers repeated conflict resolutions | `rerere.enabled = true`, `rerere.autoupdate = true` |
| Rebases stash dirty work and move stacked branches | `rebase.autoStash = true`, `rebase.updateRefs = true`, `rebase.autosquash = true` |
| `git commit` always shows the diff below the message | `commit.verbose = true` (editor is `nvim`) |
| First `git push` on a new branch sets upstream | `push.autoSetupRemote = true` |
| Recent branches first; semantic tag order; column layout | `branch.sort = -committerdate`, `tag.sort = version:refname`, `column.ui = auto` |
| Mistyped subcommands ask before running | `help.autocorrect = prompt` |

Custom subcommands and aliases worth remembering: `git hunks` (`git hunks -h`),
`git snap [N]`, `git dstat [base]`, `git bdiff [base]`, `git pf`
(`--force-with-lease`), `git up` (`pull --rebase`), `git branches`.

## Pagers, `rg`, `psql`, `gh` / `glab`, `ssh`

| Tool | What changed |
|---|---|
| `less` | Smart-case search (`-i`), quits if output fits one screen (`-F`), incremental search (`--incsearch`), mouse wheel scrolls (`--mouse`), search hits sit 30% down (`-j .3`) |
| `man` | Opens in `nvim +Man!`: `q` quits, `Ctrl-]` follows a referenced man page, `Ctrl-o` goes back, `gO` shows the section outline |
| `rg` | Defaults from `~/.config/ripgrep/config`: smart-case, searches dotfiles (skips `.git/`), caps displayed lines at 150 columns. Pass `--no-config` or `-u` to bypass |
| `psql` | Unicode box tables, `ON_ERROR_ROLLBACK interactive` (typos do not abort an open transaction), horizontal scroll in pager (`Left` / `Right` instead of wrapping) |
| `gh` | SSH protocol, `nvim` editor, aliases `gh co` (`pr checkout`) and `gh pv` (`pr view --web`) |
| `glab` | Update check and telemetry disabled via env; aliases `glab co` (`mr checkout`), `glab mv` (`mr view --web`), `glab ci` (`pipeline ci`). `config.yml` stays local (holds hosts/tokens) |
| `ssh` | Keepalives (`60s` x 3), automatic connection multiplexing (`10m` persist under `~/.ssh/cm-*`), hashed `known_hosts`. Private hosts go in `~/.ssh/config.local` or `~/.ssh/config.d/*.conf` (included first) |
| `diff`, `ip` | Aliased with `--color=auto` / `-color=auto`; `replace` now uses `rg` instead of `ag` |

History files for `less`, `psql`, `python` and `sqlite` live under
`~/.local/state/` instead of `$HOME`.

## Local overrides

Machine-private settings live outside this repo (usually in `~/dotfiles-local`):

| Tool | Local file |
|---|---|
| Shell / aliases | `~/.bashrc.local`, `~/.bashrc.host`, `~/.aliases.local` |
| Git | `~/.config/git/config.local` |
| tmux | `~/.tmux.conf.local` |
| SSH | `~/.ssh/config.local`, `~/.ssh/config.d/*.conf` |
| psql | `~/.psqlrc.local` |
| Neovim | `~/.config/nvim/local.lua` |
