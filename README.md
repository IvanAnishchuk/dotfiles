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
