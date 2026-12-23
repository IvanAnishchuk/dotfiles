# AGENTS.md

Guidance for coding agents working in this repository.

## What this repo is

Personal dotfiles, forked and rewritten from thoughtbot/dotfiles, optimized for **bash + neovim** and managed with [rcm](https://github.com/thoughtbot/rcm). Almost every change works by symlinking from `$HOME` into this repo.

## Installing and updating

```sh
# first time only
env RCRC=$HOME/dotfiles/rcrc rcup
# after adding or renaming files here, or pulling
rcup
```

`rcrc` sets `DOTFILES_DIRS="$HOME/dotfiles-local $HOME/dotfiles"` (so `~/dotfiles-local` overrides anything here) and `EXCLUDES` repo-only entries (`README.md`, `LICENSE`, `AGENTS.md`, `docs`, `archive`, `tests`, `install.sh`). Editing an existing file in place does not require re-running `rcup`.

For devcontainers and fresh Linux hosts without `rcm` or Neovim preinstalled, `./install.sh` ensures `rcm`, `nvim` (>= 0.12), `rg`, `fzf`, `tree-sitter`, and `tmux` (when root/sudo is available) and runs `rcup -f`.

`hooks/post-up` runs automatically after `rcup`: ensures `$XDG_STATE_HOME` exists, touches `~/.psqlrc.local`, starts `nvim --headless +qa` so `vim.pack` installs missing plugins at locked revisions, and refreshes `fc-cache` when available.

## Layout conventions

- **Top-level files** (`bashrc`, `aliases`, `profile`, `inputrc`, `tmux.conf`, `psqlrc`, …) become `~/.<name>` via rcm — do not add a leading dot. Any top-level repo-only file or directory (without a leading dot) must be added to `EXCLUDES` in `rcrc`.
- **`config/`** maps to `~/.config/` (e.g. `config/nvim/init.lua` → `~/.config/nvim/init.lua`). Prefer XDG paths here for new configs.
- **`bin/`** maps to `~/.bin`, which `profile` prepends to `PATH`. A script named `git-<name>` runs as `git <name>` (e.g. `bin/git-hunks`, `git hunks -h`).
- **`local/`** maps to `~/.local/` (man pages such as `local/share/man/man1/git-hunks.1`). `profile` prepends `~/.local/share/man` to `MANPATH`, because Gentoo sets `MANPATH` and man-db stops deriving man directories from `PATH`.
- **`tests/`** holds bats tests for `bin/` (excluded in `rcrc`). Run with `bats ~/dotfiles/tests` (requires `dev-util/bats`, `bats-support`, `bats-assert`). Tests run in fresh repos with global/system git config disabled; `tests/fake-git/git` stands in for patch mode; `bin/git-hunks` guards `main` so unit tests can source it.
- **`tag-<name>/`** and **`host-<name>/`** are rcm tag/host directories for non-universal files (so headless hosts and devcontainers only get the portable root configs):
  - `tag-desktop/`: GUI workstation configs (`config/ghostty/`, `config/mpv/`, `config/android-studio/`, `fonts/`, and `gnupg/gpg-agent.conf` with `pinentry-gnome3`).
  - `tag-gpg/`: GnuPG configs (`gnupg/gpg.conf`, `gnupg/dirmngr.conf`, headless `gnupg/gpg-agent.conf`).
  - `tag-openrc/`: OpenRC user services (`config/rc/init.d/`, `bin/gsd-xsettings-xwayland`).
  - `host-g94/`: workstation-specific configs (`rcrc` enabling `TAGS="desktop openrc gpg"`, `config/mpd/mpd.conf`, `gradle/gradle.properties`).
- **`hooks/`** contains rcm lifecycle hooks (`post-up`).
- **`bashrc`** points `SSH_AUTH_SOCK` at `gpgconf --list-dirs agent-ssh-socket` only when that socket exists (`-S`), preserving forwarded `SSH_AUTH_SOCK` in containers.
- **`docs/`** holds cheatsheets and design notes (excluded in `rcrc`). Update `docs/cli-cheatsheet.md` and `docs/nvim-cheatsheet.md` when adding or changing bindings or defaults.

## Local-override pattern

Machine-private settings live **outside** this repo (typically in `~/dotfiles-local`). Follow this pattern for new configs instead of hardcoding host-specific values:

- `~/.aliases.local` (from `aliases`)
- `~/.bashrc.local`, `~/.bashrc.host` (from `bashrc`)
- `~/.config/nvim/local.lua` (loaded last by `config/nvim/init.lua`)
- `~/.config/git/config.local` (included by `config/git/config`)
- `~/.tmux.conf.local` (sourced last by `tmux.conf`)
- `~/.psqlrc.local` (included last by `psqlrc`)
- `~/.ssh/config.local` and `~/.ssh/config.d/*.conf` (included first by `ssh/config`, because OpenSSH uses first-match-wins)

## Neovim

The whole config is `config/nvim/init.lua`, using Neovim 0.12+'s built-in `vim.pack`. Exact plugin revisions are pinned in `config/nvim/nvim-pack-lock.json` (tracked and symlinked; neovim rewrites it in place, so commit lockfile diffs). Per-server rationales, workarounds, and `vim.pack` maintenance commands are documented inline in `init.lua` — read the relevant section before editing.

Guardrails and user preferences:

- Leader is `,`. Give new mappings a `desc` (shown by `mini.clue`), update `docs/nvim-cheatsheet.md`, and never map bare `gr` (collides with Neovim's built-in `gr*` defaults like `grr`).
- **Completion (`blink.cmp`):** `<Tab>` / `<S-Tab>` roll through suggestions and insert as they go; `<Tab>` must not accept.
- **Formatting (`conform.nvim`):** `<space>f` on demand; format-on-save only for Python, Rust, and Go (`g:autoformat = v:false` disables it).
- **Python:** `ruff` always runs (`config/ruff/ruff.toml` is a user-level fallback only when a project has no ruff config — keep it limited to small rule additions). Type checkers are auto-detected per project (`python_checkers_at` in `init.lua`: every configured checker runs; `basedpyright` in `standard` mode is the no-config default; `pylsp` + `pylsp-mypy` bridges projects whose mypy config uses `plugins`). Per-project overrides belong in a project-root `.python-checkers` file (ignored globally in `config/git/ignore`) — never enumerate projects in `local.lua`.
- **Lua:** `emmylua_ls` is the default, `lua_ls` only where `.luarc.json(c)` selects it. Never let both attach to the same buffer.
- **LaTeX:** Do not add the `latex` tree-sitter parser (conflicts with VimTeX syntax; `bibtex` is fine).
- **Tree-sitter:** Keep `max_jobs = 2` on `nvim-treesitter` `install`/`update` calls (default is 100 parallel compiles).
- **Debugging (`nvim-dap`):** `lldb-dap` for C/C++/Rust (not gdb), `dlv` for Go, `debugpy-adapter` for Python.
- **External tools:** LSPs, formatters, and debug adapters come from Portage (or the user's local overlay) — never install them via `uv tool`/`pip` and do not offer to write ebuilds (e.g. `pylsp-mypy`). `rust-analyzer` needs `rust-analyzer` and `rust-src` USE flags on `dev-lang/rust-bin`.
- **`lean.nvim`:** Installed from the user's fork `IvanAnishchuk/lean.nvim` (clone at `~/src/IvanAnishchuk/lean.nvim`, which holds its own branching and spec instructions).
- **On trial:** Plugins marked `-- on trial:` in `init.lua` can be removed freely if dropped.

## Session environment, Android Studio, Gradle

- `profile` (`~/.profile`) defines the graphical session environment: GDM starts GNOME through a login shell, `/etc/user/init.d/gnome-shell-wayland` copies its environment, and menu-launched apps inherit it. `bash_profile` only sources `profile`; keep it that way. Put variables that GUI apps need in `profile` (POSIX sh; takes effect at next login).
- `tag-desktop/config/android-studio/studio64.vmoptions` holds JVM overrides via `STUDIO_VM_OPTIONS` (set in `profile`), avoiding versioned `~/.config/Google/AndroidStudio<version>/` dirs. List only differences from `/opt/android-studio/bin/studio64.vmoptions`. Never set `STUDIO_JDK` or `STUDIO_GRADLE_JDK`.
- `host-g94/gradle/gradle.properties` (`~/.gradle` symlinks to the data disk) overrides project keys globally. Do not set `org.gradle.jvmargs` (would replace per-project flags such as `--add-exports`) or global configuration cache there.

## OpenRC user services (`tag-openrc/config/rc/`)

`tag-openrc/config/rc/init.d/` maps to `~/.config/rc/init.d/` (OpenRC user mode). A script with the same name as one in `/etc/user/init.d/` replaces the packaged service; preserve each override's header comment explaining why it is needed.

- Own services: `gpg-agent`, `mpd`, `deluge` (see `docs/openrc-user-services-design.md`).
- Overrides of `gnome-session-openrc`: `gnome-shell`, `gnome-settings-daemon`, `gnome-session-init`, `gsd-xsettings-xwayland` (with `bin/gsd-xsettings-xwayland`). Log in to plain "GNOME" (no `gnome-session.gnome-classic`).
- `dbus` overrides the `sys-apps/dbus` user service and starts **no daemon**. GDM (`gdm-wayland-session`) starts the session bus inside the login session, and `/etc/dbus-1/session.d/runtime-listen.conf` (root-owned, outside this repo) makes it also listen on `$XDG_RUNTIME_DIR/bus`. This override only waits for that socket so dependent services keep working. **Never** add `dbus` to the user `boot` or `default` runlevel: `openrc-user` runs in a seatless `background` elogind session, which strands D-Bus-activated apps there and suppresses GDM's bus.

Runlevel membership lives in `~/.config/rc/runlevels/` (untracked) — change it only with `rc-update --user`, never through rcm:

```sh
rc-update --user add deluge default
for s in gnome-session.gnome gpg-agent gsd-xsettings-xwayland mpd pipewire pipewire-pulse wireplumber; do
	rc-update --user add "$s" gnome-session
done
rc-update --user -s add default gnome-session   # gnome-session stacks default
```

Login verification: `rc-status --user --all` (nothing failed), `loginctl list-sessions` (GDM login has a seat, `openrc-user` has none), and `/proc/<pid>/cgroup` (gnome-shell, the session `dbus-daemon`, and desktop apps share the login session). Service logs go via `logger` to `/var/log/everything` (root-only).

## Git (`config/git/`)

- Commits are signed by default (`commit.gpgsign = true`; override in `~/.config/git/config.local` on hosts without a signing key).
- `config/git/ignore` is the global `core.excludesFile` — never add `AGENTS.md` or `CLAUDE.md` here.

## When editing

- Prefer the local-override pattern over host-specific branching.
- Write config paths using their final `$HOME` symlink locations (`~/.config/…`), not `~/dotfiles/config/…`.
- Remember any new top-level file or directory without a leading dot becomes `~/.<name>` on `rcup` unless added to `EXCLUDES` in `rcrc`.
- Do not add unused `Pipfile`, `requirements*.txt`, or lockfiles anywhere in this repo — GitHub raises Dependabot alerts for them.
