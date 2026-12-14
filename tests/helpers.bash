# shellcheck shell=bash disable=SC2154,SC2034 # bats' run sets $output and $status; the .bats files use HUNKS and REAL_GIT
# Shared setup for the bats tests of bin/git-hunks.
#
# Every test gets a fresh repository in its own BATS_TEST_TMPDIR, with git
# isolated from the user's configuration: no global or system config, so no
# hooks template, no commit signing, no autocrlf. A test that wants a setting
# sets it in the repository.

# Gentoo installs bats-support and bats-assert under /usr/share.
BATS_LIB_PATH="${BATS_LIB_PATH:+$BATS_LIB_PATH:}/usr/share"
bats_load_library bats-support
bats_load_library bats-assert

HUNKS_BIN=$(cd "$BATS_TEST_DIRNAME/../bin" && pwd)
HUNKS=$HUNKS_BIN/git-hunks
REAL_GIT=$(command -v git)

common_setup() {
	export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1
	export GIT_AUTHOR_NAME=test GIT_AUTHOR_EMAIL=test@example.invalid
	export GIT_COMMITTER_NAME=test GIT_COMMITTER_EMAIL=test@example.invalid
	export PATH="$HUNKS_BIN:$PATH" # `git hunks` finds git-hunks here
	REPO=$BATS_TEST_TMPDIR/repo
	git init -q -b main "$REPO"
	cd "$REPO" || return 1
}

# base_fixture: a committed repository with
#   a.txt    40 lines "a line N"
#   b.txt    two lines
#   s.sh     a script, not executable
#   d e.txt  a name with a space
base_fixture() {
	seq 1 40 | sed 's/^/a line /' >a.txt
	printf 'b one\nb two\n' >b.txt
	printf '#!/bin/sh\necho s\n' >s.sh
	printf 'space one\n' >'d e.txt'
	git add a.txt b.txt s.sh 'd e.txt'
	git commit -qm base
}

# change_all: unstaged changes of every kind on top of base_fixture:
#   a.txt    two hunks (lines 2 and 35)
#   b.txt    one hunk
#   s.sh     a mode change only
#   d e.txt  one hunk
#   c.txt    a new file, known through add -N
change_all() {
	sed -i 's/^a line 2$/a line 2 CHANGED/; s/^a line 35$/a line 35 CHANGED/' a.txt
	printf 'b one\nb two CHANGED\n' >b.txt
	chmod +x s.sh
	printf 'space one CHANGED\n' >'d e.txt'
	printf 'new c\n' >c.txt
	git add -N c.txt
}

# NASTY_NAMES: file names that git quotes, and some it does not.
NASTY_NAMES=(
	'plain.txt' 'q"x.txt' 'back\slash.txt' '"starts.txt' 'colon:name.txt'
	' lead space.txt' 'ünï.txt' $'tab\there.txt' $'new\nline.txt'
	$'bell\a.txt' $'bs\b.txt' $'vt\v.txt' $'ff\f.txt' $'cr\r.txt'
	$'esc\033x.txt' $'one\001.txt' $'del\177.txt'
)

# nasty_files: one committed file for each of NASTY_NAMES, two lines each.
nasty_files() {
	local p
	for p in "${NASTY_NAMES[@]}"; do
		printf 'first\nsecond\n' >"$p"
	done
	git add -- "${NASTY_NAMES[@]}"
	git commit -qm nasty
}

# add_submodule <path>: a submodule at <path> with one commit, committed in
# the repository.
add_submodule() {
	local src=$BATS_TEST_TMPDIR/subsrc
	git init -q -b main "$src"
	git -C "$src" commit -q --allow-empty -m one
	git -c protocol.file.allow=always submodule add -q "$src" "$1"
	git commit -qm "add $1"
}

# submodule_commit <path>: a new commit checked out in the submodule.
submodule_commit() {
	git -C "$1" commit -q --allow-empty -m "next in $1"
}

# state: everything a git hunks run could change, for before/after checks.
state() {
	git rev-parse -q --verify HEAD || echo 'no HEAD'
	git ls-files -s
	git diff --binary
	git stash list --format='%H'
	git ls-files -o --exclude-standard
	find . -path ./.git -prune -o -type f -perm -u+x -print | sort
}

# assert_state <before>: the repository is in the state saved before.
assert_state() {
	local now
	now=$(state)
	if [[ $now != "$1" ]]; then
		diff <(printf '%s\n' "$1") <(printf '%s\n' "$now") | fail
	fi
}

# token_of: the token from the output of the last `run git hunks ... list`.
token_of() {
	sed -n 's/^token //p' <<<"$output"
}

# list_token [--stage|--unstage|--stash] [-- <pathspec>...]: runs list and
# prints the token.
list_token() {
	local field=()
	case ${1-} in
	--stage | --unstage | --stash)
		field=("$1")
		shift
		;;
	esac
	git hunks "${field[@]}" list "$@" | sed -n 's/^token //p'
}

# hunk_text <path:k/n>: the text `list` printed for that hunk, from $output,
# without its === line.
hunk_text() {
	# through ENVIRON, not -v: awk would turn the \" and \n of quoted paths
	# into the characters
	H="=== $1 " awk 'index($0, ENVIRON["H"]) == 1 {f = 1; next} /^=== |^token /{f = 0} f' <<<"$output"
}

# staged_line <path> <n>: line n of the file's staged version.
staged_line() {
	git show ":$1" | sed -n "${2}p"
}
