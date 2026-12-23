# dotfiles

Personal dotfiles, originally forked and rewritten from thoughtbot/dotfiles.
Targeted at **bash + neovim + Gentoo/OpenRC**, managed with
[rcm](https://github.com/thoughtbot/rcm).

## Install

Clone this repo to `~/dotfiles` and (optionally) private overrides to
`~/dotfiles-local`, then install with `rcm`:

```sh
# first time only
env RCRC=$HOME/dotfiles/rcrc rcup

# after pulling or adding/renaming files
rcup
```

`rcup` symlinks everything here into `$HOME` (with `~/dotfiles-local` taking
precedence) and runs `hooks/post-up` to bootstrap `$XDG_STATE_HOME`,
`~/.psqlrc.local`, Neovim's `vim.pack` plugins, and the font cache.

Desktop, GnuPG, OpenRC user service, and machine-specific configs live under
`tag-desktop/`, `tag-gpg/`, `tag-openrc/`, and `host-<name>/`, so headless
hosts and devcontainers only receive the portable root configs by default.

### Devcontainers / fresh Linux hosts

```sh
./install.sh
```

`install.sh` ensures `rcm`, `nvim` (>= 0.12), `rg`, `fzf`, `tree-sitter`, and
`tmux` (when root/sudo is available) are installed, then links the dotfiles via
`rcup -f`. It is also picked up automatically by
`devcontainer up --dotfiles-repository <url>`.

## Local overrides

Machine-private settings live outside this repo (typically in `~/dotfiles-local`):

- `~/.aliases.local`
- `~/.bashrc.local`, `~/.bashrc.host`
- `~/.config/git/config.local`
- `~/.config/nvim/local.lua`
- `~/.tmux.conf.local`
- `~/.psqlrc.local`
- `~/.ssh/config.local` and `~/.ssh/config.d/*.conf`

## Docs

- [`docs/cli-cheatsheet.md`](docs/cli-cheatsheet.md) — shell, tmux, git, fzf, and CLI shortcuts
- [`docs/nvim-cheatsheet.md`](docs/nvim-cheatsheet.md) — Neovim keybindings, LSPs, and plugins
- [`docs/openrc-user-services-design.md`](docs/openrc-user-services-design.md) — OpenRC user services design notes
