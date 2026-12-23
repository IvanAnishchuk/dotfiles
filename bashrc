# ~/.bashrc (based on Gentoo /etc/skel/.bashrc)
#
# This file is sourced by all *interactive* bash shells on startup,
# including some apparently interactive shells such as scp and rcp
# that can't tolerate any output.  So make sure this doesn't display
# anything or bad things will happen !

# Test for an interactive shell.  There is no need to set anything
# past this point for scp and rcp, and it's important to refrain from
# outputting anything in those cases.
if [[ $- != *i* ]] ; then
	# Shell is non-interactive.  Be done now!
	return
fi

# Enable vi mode -- the only thing bash is good at
set -o vi

# Editor & pagers
export EDITOR=nvim
export VISUAL=nvim
export LESS='-R -M -i -F --incsearch --mouse --wheel-lines=3 --shift 5 -j .3'
export LESSHISTFILE="${XDG_STATE_HOME:-$HOME/.local/state}/lesshst"
if command -v nvim >/dev/null; then
	export MANPAGER='nvim +Man!'
fi
export PSQL_PAGER='less -iMFXSx4R'

# Keep CLI history files out of $HOME
export PYTHON_HISTORY="${XDG_STATE_HOME:-$HOME/.local/state}/python_history"
export SQLITE_HISTORY="${XDG_STATE_HOME:-$HOME/.local/state}/sqlite_history"

# glab: keep config.yml local (it holds hosts/tokens/timestamps), silence nags here
export GLAB_CHECK_UPDATE=false
export GLAB_SEND_TELEMETRY=0

# ripgrep user defaults
if [[ -r "${HOME}/.config/ripgrep/config" ]]; then
	export RIPGREP_CONFIG_PATH="${HOME}/.config/ripgrep/config"
fi

# gpg askpass requires this
if GPG_TTY=$(tty 2>/dev/null); then
	export GPG_TTY
else
	unset GPG_TTY
fi
# gpg agent for ssh (only override SSH_AUTH_SOCK if gpg-agent's socket is live,
# so containers with a forwarded SSH_AUTH_SOCK keep working)
if command -v gpgconf >/dev/null; then
	_gpg_ssh_sock="$(gpgconf --list-dirs agent-ssh-socket)"
	if [[ -S $_gpg_ssh_sock ]]; then
		export SSH_AUTH_SOCK="$_gpg_ssh_sock"
	fi
	unset _gpg_ssh_sock
fi

# Disable XON/XOFF flow control so Ctrl-S works for forward history search
if [[ -t 0 ]]; then
	stty -ixon
fi

# Reset cursor to steady block before executing a command so programs don't
# inherit vi-insert's bar cursor from inputrc
if [[ ${TERM:-dumb} != dumb && ${PS0-} != *'\e[2 q'* ]]; then
	PS0+='\e[2 q'
fi

# History
HISTSIZE=100000
HISTFILESIZE=100000
HISTCONTROL=ignoreboth:erasedups
HISTIGNORE='ls:ll:la:lh:pwd:bg:fg:exit:clear:history'
HISTTIMEFORMAT='%F %T '
shopt -s histappend cmdhist lithist histverify

# Interactive shell ergonomics
shopt -s checkwinsize globstar extglob cdspell dirspell autocd checkjobs

# Prompt: shortened paths + git status + exit code on failure + live history flush
PROMPT_DIRTRIM=3

if [[ -r /usr/share/git/git-prompt.sh ]]; then
	# shellcheck source=/dev/null
	source /usr/share/git/git-prompt.sh
	export GIT_PS1_SHOWDIRTYSTATE=1
	export GIT_PS1_SHOWSTASHSTATE=1
	export GIT_PS1_SHOWUPSTREAM=auto
	export GIT_PS1_SHOWCONFLICTSTATE=yes
fi

__prompt_command() {
	local ret=$?
	history -a

	local color=0
	if [[ -z ${NO_COLOR-} && ${TERM:-dumb} != dumb ]]; then
		color=1
	fi

	local status_part=''
	if (( ret != 0 )); then
		if (( color )); then
			status_part="\[\e[01;31m\][${ret}]\[\e[00m\] "
		else
			status_part="[${ret}] "
		fi
	fi

	local ps1_start ps1_end
	if (( ! color )); then
		ps1_start="${status_part}\u@\h \w"
		ps1_end=' \$ '
		unset GIT_PS1_SHOWCOLORHINTS
	elif (( EUID == 0 )); then
		ps1_start="${status_part}\[\e[01;31m\]\h\[\e[01;34m\] \w\[\e[00m\]"
		ps1_end='\[\e[01;34m\] \$\[\e[00m\] '
		export GIT_PS1_SHOWCOLORHINTS=1
	else
		ps1_start="${status_part}\[\e[01;32m\]\u@\h\[\e[01;34m\] \w\[\e[00m\]"
		ps1_end='\[\e[01;34m\] \$\[\e[00m\] '
		export GIT_PS1_SHOWCOLORHINTS=1
	fi

	if declare -F __git_ps1 >/dev/null; then
		__git_ps1 "$ps1_start" "$ps1_end" ' (%s)'
	else
		PS1="${ps1_start}${ps1_end}"
	fi

	return "$ret"
}

__has_prompt_command() {
	local cmd
	for cmd in "${PROMPT_COMMAND[@]}"; do
		[[ $cmd == "$1" ]] && return 0
	done
	return 1
}

if ! __has_prompt_command __prompt_command; then
	if [[ $(declare -p PROMPT_COMMAND 2>/dev/null) == "declare -a "* ]]; then
		PROMPT_COMMAND=(__prompt_command "${PROMPT_COMMAND[@]}")
	elif [[ -n ${PROMPT_COMMAND-} ]]; then
		PROMPT_COMMAND=(__prompt_command "$PROMPT_COMMAND")
	else
		PROMPT_COMMAND=(__prompt_command)
	fi
fi
unset -f __has_prompt_command

# fzf key bindings and ** completion (must come after `set -o vi`)
if command -v fzf >/dev/null; then
	if command -v rg >/dev/null; then
		export FZF_DEFAULT_COMMAND='rg --files --hidden --glob "!.git"'
		export FZF_CTRL_T_COMMAND="$FZF_DEFAULT_COMMAND"
	fi
	# Keep ANSI colors so fzf follows Ghostty's TokyoNight Day/Moon auto-switch
	export FZF_DEFAULT_OPTS='--height=40% --layout=reverse --border=rounded --info=inline-right --cycle --bind=ctrl-/:toggle-preview'
	export FZF_CTRL_T_OPTS="--preview 'if [ -d {} ]; then tree -C -L 2 {} 2>/dev/null || ls -la {}; else head -n 100 {}; fi' --preview-window=right:50%:wrap"
	export FZF_ALT_C_OPTS="--preview 'tree -C -L 2 {} 2>/dev/null || ls -la {}' --preview-window=right:50%"
	if command -v wl-copy >/dev/null; then
		export FZF_CTRL_R_OPTS="--preview 'echo {}' --preview-window=up:3:hidden:wrap --bind 'ctrl-y:execute-silent(printf %s {2..} | wl-copy)+abort' --header 'Ctrl-/: preview · Ctrl-Y: copy'"
	else
		export FZF_CTRL_R_OPTS="--preview 'echo {}' --preview-window=up:3:hidden:wrap --header 'Ctrl-/: preview'"
	fi
	if fzf --bash >/dev/null 2>&1; then
		eval "$(fzf --bash)"
	elif [[ -r /usr/share/fzf/key-bindings.bash ]]; then
		# shellcheck source=/dev/null
		source /usr/share/fzf/key-bindings.bash
	fi
fi

# Aliases and host/local overrides (last so they can override anything above)
if [[ -r "${HOME}/.aliases" ]]; then
	# shellcheck source=/dev/null
	source "${HOME}/.aliases"
fi
if [[ -r "${HOME}/.bashrc.host" ]]; then
	# shellcheck source=/dev/null
	source "${HOME}/.bashrc.host"
fi
if [[ -r "${HOME}/.bashrc.local" ]]; then
	# shellcheck source=/dev/null
	source "${HOME}/.bashrc.local"
fi
