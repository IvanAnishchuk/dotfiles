#!/usr/bin/env bats
# Integration tests: git hunks run as a command in throwaway repositories.

setup() {
	load helpers
	common_setup
	base_fixture
}

# edit_from <token> <path:k> <hunk text> [args...]: edit with the hunk on stdin.
edit_from() {
	local tok=$1 ref=$2 text=$3
	shift 3
	printf '%s\n' "$text" | git hunks edit "$tok" "$ref" - "$@"
}

# fake_git <mode>: from now on, git's patch mode is tests/fake-git/git in <mode>.
fake_git() {
	export REAL_GIT FAKE_GIT=$1 FAKE_GIT_COUNT=$BATS_TEST_TMPDIR/fake-git-count
	PATH="$BATS_TEST_DIRNAME/fake-git:$PATH"
}

# --- help ----------------------------------------------------------------------------

@test "help: -h shows the usage and explains the token and add -N" {
	run git hunks -h
	assert_success
	assert_line --index 0 --regexp '^usage: git hunks'
	assert_output --partial 'token stands for'
	assert_output --partial 'git add -N'
}

@test "help: -h after a field" {
	run git hunks --stash -h
	assert_success
	assert_output --partial 'usage: git hunks'
}

@test "help: no arguments is a usage error that points to -h" {
	run git hunks
	assert_failure 2
	assert_output --partial 'git hunks -h'
}

@test "help: -h works outside a repository" {
	cd /
	run "$HUNKS" -h
	assert_success
}

# --- list ----------------------------------------------------------------------------

@test "list: a clean tree says No changes and still gives a token" {
	run git hunks list
	assert_success
	assert_line --index 0 'No changes.'
	assert_line --regexp '^token [0-9a-f]{12}$'
}

@test "list: every kind of hunk, numbered per file, changing nothing" {
	change_all
	local before
	before=$(state)
	run git hunks list
	assert_success
	assert_line --regexp '^=== a\.txt:1/2 \(this hunk\)$'
	assert_line --regexp '^=== a\.txt:2/2 \(this hunk\)$'
	assert_line --regexp '^=== b\.txt:1/1 \(this hunk\)$'
	assert_line --regexp '^=== c\.txt:1/1 \(addition\)$'
	assert_line --regexp '^=== d e\.txt:1/1 \(this hunk\)$'
	assert_line --regexp '^=== s\.sh:1/1 \(mode change\)$'
	assert_state "$before"
}

@test "list: --unstage shows staged hunks only" {
	change_all
	git add a.txt s.sh
	run git hunks --unstage list
	assert_success
	assert_line --regexp '^=== a\.txt:1/2 '
	assert_line --regexp '^=== s\.sh:1/1 \(mode change\)$'
	refute_line --regexp '^=== b\.txt'
}

@test "list: --stash is a dry run that changes nothing" {
	sed -i 's/^a line 2$/a line 2 CHANGED/; s/^a line 35$/a line 35 CHANGED/' a.txt
	printf 'b one\nb two CHANGED\n' >b.txt
	git add b.txt
	echo 'b three' >>b.txt
	local before
	before=$(state)
	run git hunks --stash list
	assert_success
	assert_line --regexp '^=== a\.txt:2/2 '
	assert_line --regexp '^=== b\.txt:1/1 '
	assert_state "$before"
}

@test "list: a pathspec limits the hunks" {
	change_all
	run git hunks list -- a.txt
	assert_line --regexp '^=== a\.txt:1/2 '
	refute_line --regexp '^=== b\.txt'
}

@test "list: from a subdirectory, pathspecs are relative to it" {
	mkdir sub
	printf 'x one\n' >sub/x.txt
	git add sub/x.txt
	git commit -qm sub
	printf 'x one CHANGED\n' >sub/x.txt
	sed -i 's/^a line 2$/a line 2 CHANGED/' a.txt
	cd sub
	run git hunks list -- x.txt
	assert_line --regexp '^=== sub/x\.txt:1/1 '
	refute_line --regexp '^=== a\.txt'
	run git hunks list
	assert_line --regexp '^=== a\.txt:1/1 '
	assert_line --regexp '^=== sub/x\.txt:1/1 '
}

# --- apply: refusals --------------------------------------------------------------------

@test "apply: refusals change nothing" {
	change_all
	local tok before
	tok=$(list_token)
	before=$(state)

	run git hunks apply "$tok" a.txt:9
	assert_failure 1
	assert_output --partial 'no hunk a.txt:9'
	assert_state "$before"

	run git hunks apply "$tok" a.txt
	assert_failure 1
	assert_output --partial 'not a path:k reference'

	run git hunks apply 000000000000 a.txt:1
	assert_failure 1
	assert_output --partial 'token mismatch'

	run git hunks --unstage apply "$tok" a.txt:1
	assert_failure 1
	assert_output --partial 'token mismatch'

	run git hunks apply "$tok" a.txt:1 -- a.txt
	assert_failure 1
	assert_output --partial 'token mismatch'

	assert_state "$before"
}

@test "apply: refused after the worktree changed" {
	change_all
	local tok before
	tok=$(list_token)
	echo extra >>b.txt
	before=$(state)
	run git hunks apply "$tok" a.txt:1
	assert_failure 1
	assert_output --partial 'token mismatch'
	assert_state "$before"
}

@test "apply: a token from a subdirectory is refused at the top" {
	mkdir sub
	printf 'x\n' >sub/x.txt
	git add sub/x.txt
	git commit -qm sub
	printf 'y\n' >sub/x.txt
	local tok before
	tok=$(cd sub && list_token -- x.txt)
	before=$(state)
	run git hunks apply "$tok" sub/x.txt:1 -- x.txt
	assert_failure 1
	assert_state "$before"
	cd sub
	run git hunks apply "$tok" sub/x.txt:1 -- x.txt
	assert_success
}

# --- apply ----------------------------------------------------------------------------------

@test "apply --stage: chosen hunks only, of every kind" {
	change_all
	local tok
	tok=$(list_token)
	run git hunks apply "$tok" a.txt:2 'd e.txt:1' s.sh:1 c.txt:1
	assert_success
	assert_line 'stage a.txt:2/2 (this hunk)'
	assert_line 'done; review with: git diff --cached'
	assert_equal "$(staged_line a.txt 35)" 'a line 35 CHANGED'
	assert_equal "$(staged_line a.txt 2)" 'a line 2'
	assert_equal "$(git show ':d e.txt')" 'space one CHANGED'
	assert_equal "$(git ls-files -s s.sh | cut -c1-6)" 100755
	assert_equal "$(git show :c.txt)" 'new c'
	assert_equal "$(git diff --cached --name-only -- b.txt)" ''
	run git hunks apply "$tok" a.txt:1
	assert_failure 1
	assert_output --partial 'token mismatch'
}

@test "apply --unstage: a hunk and a mode change, keeping the worktree" {
	change_all
	git add a.txt s.sh 'd e.txt'
	local tok
	tok=$(list_token --unstage)
	run git hunks --unstage apply "$tok" a.txt:2 s.sh:1
	assert_success
	assert_equal "$(staged_line a.txt 35)" 'a line 35'
	assert_equal "$(staged_line a.txt 2)" 'a line 2 CHANGED'
	assert_equal "$(git ls-files -s s.sh | cut -c1-6)" 100644
	assert_equal "$(git show ':d e.txt')" 'space one CHANGED'
	grep -q '^a line 35 CHANGED$' a.txt
}

@test "apply --stash: one hunk into a new stash entry, index kept" {
	sed -i 's/^a line 2$/a line 2 CHANGED/; s/^a line 35$/a line 35 CHANGED/' a.txt
	printf 'b one\nb two CHANGED\n' >b.txt
	git add b.txt
	local tok index
	tok=$(list_token --stash)
	index=$(git ls-files -s)
	run git hunks --stash apply "$tok" a.txt:1
	assert_success
	assert_line 'done; review with: git stash show -p'
	assert_equal "$(git stash list | wc -l)" 1
	assert_equal "$(git ls-files -s)" "$index"
	refute grep -q '^a line 2 CHANGED$' a.txt
	grep -q '^a line 35 CHANGED$' a.txt
	run git stash show -p
	assert_line '+a line 2 CHANGED'
	refute_line '+a line 35 CHANGED'
}

@test "apply: stage a deletion, then unstage it" {
	rm b.txt
	local tok
	tok=$(list_token)
	run git hunks list
	assert_line --regexp '^=== b\.txt:1/1 \(deletion\)$'
	run git hunks apply "$tok" b.txt:1
	assert_success
	refute git ls-files --error-unmatch b.txt
	tok=$(list_token --unstage)
	run git hunks --unstage apply "$tok" b.txt:1
	assert_success
	git ls-files --error-unmatch b.txt
}

@test "apply --unstage: a new file's addition, keeping the file" {
	printf 'new n\n' >n.txt
	git add n.txt
	local tok
	tok=$(list_token --unstage)
	run git hunks --unstage apply "$tok" n.txt:1
	assert_success
	[[ -f n.txt ]]
	assert_equal "$(git diff --cached --name-only -- n.txt)" ''
}

@test "apply: a hunk line ending in ]? is not taken for a prompt" {
	sed -i 's/^a line 20$/x = a[i]?/' a.txt
	local tok
	tok=$(list_token)
	run git hunks apply "$tok" a.txt:1
	assert_success
	assert_equal "$(staged_line a.txt 20)" 'x = a[i]?'
}

@test "apply: from a subdirectory with a relative pathspec" {
	mkdir sub
	printf 'x one\n' >sub/x.txt
	git add sub/x.txt
	git commit -qm sub
	printf 'x one CHANGED\n' >sub/x.txt
	cd sub
	local tok
	tok=$(list_token -- x.txt)
	run git hunks apply "$tok" sub/x.txt:1 -- x.txt
	assert_success
	assert_equal "$(git show :sub/x.txt)" 'x one CHANGED'
}

# --- edit ------------------------------------------------------------------------------------

@test "edit: a changed hunk from stdin, with list's === line" {
	change_all
	run git hunks list
	local tok h
	tok=$(token_of)
	h=$(hunk_text a.txt:2/2)
	run edit_from "$tok" a.txt:2 $'=== a.txt:2/2 (this hunk)\n'"${h//a line 35 CHANGED/a line 35 EDITED}"
	assert_success
	assert_line 'edit a.txt:2/2 (this hunk)'
	assert_equal "$(staged_line a.txt 35)" 'a line 35 EDITED'
	assert_equal "$(staged_line a.txt 2)" 'a line 2'
	grep -q '^a line 35 CHANGED$' a.txt
	assert_equal "$(git diff --cached --name-only)" 'a.txt'
	refute compgen -G '.git/hunks-edit.*'
}

@test "edit: a hunk from a file, with the diff header" {
	change_all
	run git hunks list
	local tok h
	tok=$(token_of)
	h=$(hunk_text a.txt:1/2)
	printf '%s\n' "${h//a line 2 CHANGED/a line 2 FROM FILE}" >"$BATS_TEST_TMPDIR/edited.hunk"
	run git hunks edit "$tok" a.txt:1 "$BATS_TEST_TMPDIR/edited.hunk"
	assert_success
	assert_equal "$(staged_line a.txt 2)" 'a line 2 FROM FILE'
	assert_equal "$(staged_line a.txt 35)" 'a line 35'
}

@test "edit: git recounts the @@ line after an added line" {
	change_all
	run git hunks list
	local tok h
	tok=$(token_of)
	h=$(hunk_text a.txt:2/2)
	run edit_from "$tok" a.txt:2 "${h/+a line 35 CHANGED/+a line 35 CHANGED$'\n'+an extra line}"
	assert_success
	assert_equal "$(staged_line a.txt 36)" 'an extra line'
}

@test "edit: a hunk that does not apply stages nothing and shows git's error" {
	change_all
	run git hunks list
	local tok h before
	tok=$(token_of)
	h=$(hunk_text a.txt:2/2)
	before=$(state)
	run edit_from "$tok" a.txt:2 "${h// a line 33/ a line XX}"
	assert_failure 1
	assert_output --partial 'does not apply to a.txt:2; nothing was staged'
	assert_output --partial 'patch does not apply'
	assert_state "$before"
	refute compgen -G '.git/hunks-edit.*'
}

@test "edit: refusals change nothing" {
	change_all
	local tok before
	tok=$(list_token)
	before=$(state)
	printf '@@ -1 +1 @@\n-x\n+y\n' >"$BATS_TEST_TMPDIR/some.hunk"

	run edit_from "$tok" a.txt:2 'no hunk here'
	assert_failure 1
	assert_output --partial 'no hunk in -'

	run git hunks edit "$tok" a.txt:2 "$BATS_TEST_TMPDIR/missing.hunk"
	assert_failure 1
	assert_output --partial 'cannot read'

	run git hunks edit 000000000000 a.txt:2 "$BATS_TEST_TMPDIR/some.hunk"
	assert_failure 1
	assert_output --partial 'token mismatch'

	run git hunks --unstage edit "$tok" a.txt:2 "$BATS_TEST_TMPDIR/some.hunk"
	assert_failure 1
	assert_output --partial 'with --stage only'

	run git hunks --stash edit "$tok" a.txt:2 "$BATS_TEST_TMPDIR/some.hunk"
	assert_failure 1
	assert_output --partial 'with --stage only'

	run git hunks edit "$tok" s.sh:1 "$BATS_TEST_TMPDIR/some.hunk"
	assert_failure 1
	assert_output --partial 'no edit for s.sh:1 (a mode change)'

	run git hunks edit "$tok" a.txt:7 "$BATS_TEST_TMPDIR/some.hunk"
	assert_failure 1
	assert_output --partial 'no hunk a.txt:7'

	assert_state "$before"
}

@test "edit: a deletion cannot be edited" {
	rm b.txt
	local tok before
	tok=$(list_token)
	before=$(state)
	run edit_from "$tok" b.txt:1 $'@@ -1,2 +0,0 @@\n-b one\n-b two'
	assert_failure 1
	assert_output --partial 'no edit for b.txt:1 (a deletion)'
	assert_state "$before"
}

@test "edit: a new file's addition without one line" {
	printf 'keep one\ndrop me\nkeep three\n' >n.txt
	git add -N n.txt
	run git hunks list
	assert_line --regexp '^=== n\.txt:1/1 \(addition\)$'
	local tok h
	tok=$(token_of)
	h=$(hunk_text n.txt:1/1)
	run edit_from "$tok" n.txt:1 "$(grep -v '^+drop me$' <<<"$h")"
	assert_success
	assert_equal "$(git show :n.txt)" $'keep one\nkeep three'
	grep -q '^drop me$' n.txt
}

@test "edit: the help text's pipeline, list | grep | edit" {
	printf '#!/bin/sh\nset -x\necho run\n' >run.sh
	git add -N run.sh
	local tok
	tok=$(list_token -- run.sh)
	run bash -c "git hunks list -- run.sh | grep -v '^+set -x\$' | git hunks edit $tok run.sh:1 - -- run.sh"
	assert_success
	assert_equal "$(git show :run.sh)" $'#!/bin/sh\necho run'
}

# --- harder files and states -------------------------------------------------------------------

@test "symlink: a changed target is a hunk and stages" {
	ln -s old/target link
	git add link
	git commit -qm link
	ln -sfn new/target link
	local tok
	tok=$(list_token)
	run git hunks apply "$tok" link:1
	assert_success
	assert_equal "$(git show :link)" 'new/target'
}

@test "submodule: a moved submodule stages its new commit" {
	add_submodule sub
	submodule_commit sub
	run git hunks list
	assert_success
	assert_line --regexp '^=== sub:1/1 '
	local tok
	tok=$(token_of)
	run git hunks apply "$tok" sub:1
	assert_success
	assert_equal "$(git ls-files -s sub | cut -d' ' -f2)" "$(git -C sub rev-parse HEAD)"
}

@test "submodule: moved again after list, apply is refused" {
	add_submodule sub
	submodule_commit sub
	local tok before
	tok=$(list_token)
	submodule_commit sub
	before=$(state)
	run git hunks apply "$tok" sub:1
	assert_failure 1
	assert_output --partial 'token mismatch'
	assert_state "$before"
}

@test "binary file: not offered as a hunk, nothing changes" {
	printf '\0\1\2' >bin.dat
	git add bin.dat
	git commit -qm bin
	printf '\0\3\4' >bin.dat
	sed -i 's/^a line 2$/a line 2 CHANGED/' a.txt
	local before
	before=$(state)
	run git hunks list
	assert_success
	refute_line --regexp '^=== bin\.dat'
	assert_line --regexp '^=== a\.txt:1/1 '
	assert_state "$before"
}

@test "names git quotes: listed in git's quoted form, every one stageable" {
	nasty_files
	local p
	for p in "${NASTY_NAMES[@]}"; do
		printf 'first\nCHANGED\n' >"$p"
	done
	run git hunks list
	assert_success
	assert_line --regexp '^=== "q\\"x\.txt":1/1 '
	assert_line --regexp '^=== "new\\nline\.txt":1/1 '
	assert_line --regexp '^=== "tab\\there\.txt":1/1 '
	assert_line --regexp '^=== "del\\177\.txt":1/1 '
	assert_line --regexp '^=== plain\.txt:1/1 '
	local tok refs=()
	tok=$(token_of)
	mapfile -t refs < <(sed -n 's/^=== \(.*\)\/1 (this hunk)$/\1/p' <<<"$output")
	assert_equal "${#refs[@]}" "${#NASTY_NAMES[@]}"
	run git hunks apply "$tok" "${refs[@]}"
	assert_success
	for p in "${NASTY_NAMES[@]}"; do
		assert_equal "$(git show ":$p")" $'first\nCHANGED'
	done
}

@test "names git quotes: refs may give the path raw" {
	nasty_files
	printf 'first\nCHANGED\n' >'q"x.txt'
	printf 'first\nCHANGED\n' >$'new\nline.txt'
	printf 'first\nCHANGED\n' >b.txt
	local tok
	tok=$(list_token)
	run git hunks apply "$tok" 'q"x.txt:1' $'new\nline.txt:1'
	assert_success
	assert_equal "$(git show ':q"x.txt')" $'first\nCHANGED'
	assert_equal "$(git show $':new\nline.txt')" $'first\nCHANGED'
	assert_equal "$(git diff --cached --name-only -- b.txt)" ''
}

@test "names git quotes: unstage a staged deletion" {
	nasty_files
	git rm -q -- $'tab\there.txt'
	local tok
	tok=$(list_token --unstage)
	run git hunks --unstage apply "$tok" '"tab\there.txt":1'
	assert_success
	git ls-files --error-unmatch -- $'tab\there.txt'
}

@test "names git quotes: edit with a quoted ref" {
	nasty_files
	printf 'first\nCHANGED\n' >'"starts.txt'
	run git hunks list
	local tok h
	tok=$(token_of)
	h=$(hunk_text '"\"starts.txt":1/1')
	run edit_from "$tok" '"\"starts.txt":1' "${h//+CHANGED/+EDITED}"
	assert_success
	assert_equal "$(git show ':"starts.txt')" $'first\nEDITED'
}

@test "names git quotes: pathspec with such a name" {
	nasty_files
	printf 'first\nCHANGED\n' >$'new\nline.txt'
	printf 'first\nCHANGED\n' >plain.txt
	local tok
	tok=$(list_token -- $'new\nline.txt')
	run git hunks apply "$tok" '"new\nline.txt":1' -- $'new\nline.txt'
	assert_success
	assert_equal "$(git diff --cached --name-only -- plain.txt)" ''
}

@test "a repository without commits: stage works" {
	rm -rf .git
	git init -q -b main
	printf 'one\n' >f.txt
	git add f.txt
	printf 'two\n' >f.txt
	local tok
	tok=$(list_token)
	run git hunks apply "$tok" f.txt:1
	assert_success
	assert_equal "$(git show :f.txt)" 'two'
}

@test "merge conflict: the unmerged file is skipped, others still work" {
	git checkout -q -b other
	sed -i 's/^a line 2$/a line 2 OTHER/' a.txt
	git commit -qam other
	git checkout -q main
	sed -i 's/^a line 2$/a line 2 MAIN/' a.txt
	git commit -qam main
	run git merge -q other
	assert_failure
	printf 'b one\nb two CHANGED\n' >b.txt
	local tok
	run git hunks list
	assert_success
	refute_line --regexp '^=== a\.txt'
	assert_line --regexp '^=== b\.txt:1/1 '
	tok=$(token_of)
	run git hunks apply "$tok" b.txt:1
	assert_success
	assert_equal "$(git show :b.txt)" $'b one\nb two CHANGED'
}

@test "CRLF under core.autocrlf=input: hunks and staging as git add sees them" {
	git config core.autocrlf input
	sed -i 's/^a line 2$/a line 2 CHANGED/; s/$/\r/' a.txt
	run git hunks list
	assert_success
	assert_line --regexp '^=== a\.txt:1/1 '
	local tok
	tok=$(token_of)
	run git hunks apply "$tok" a.txt:1
	assert_success
	assert_equal "$(staged_line a.txt 2)" 'a line 2 CHANGED'
}

@test "hostile git config: colour, prefixes, quoting, single key, algorithm" {
	git config color.ui always
	git config color.diff always
	git config color.interactive always
	git config interactive.singleKey true
	git config interactive.diffFilter 'sed s/^/X/'
	git config diff.noprefix true
	git config diff.mnemonicPrefix true
	git config core.quotePath true
	git config diff.algorithm histogram
	git config core.pager 'sed s/^/P/'
	change_all
	run git hunks list
	assert_success
	assert_line --regexp '^=== a\.txt:2/2 \(this hunk\)$'
	assert_line --regexp '^=== d e\.txt:1/1 '
	local tok
	tok=$(token_of)
	run git hunks apply "$tok" a.txt:2 'd e.txt:1'
	assert_success
	assert_equal "$(staged_line a.txt 35)" 'a line 35 CHANGED'
}

@test "--stash with an add -N file present: list, then apply" {
	sed -i 's/^a line 2$/a line 2 CHANGED/' a.txt
	printf 'new\n' >n.txt
	git add -N n.txt
	local before tok
	before=$(state)
	run git hunks --stash list
	assert_success
	assert_line --regexp '^=== a\.txt:1/1 '
	refute_line --regexp '^=== n\.txt'
	assert_state "$before"
	tok=$(token_of)
	run git hunks --stash apply "$tok" a.txt:1
	assert_success
	assert_equal "$(git stash list | wc -l)" 1
	assert_equal "$(git status --short)" ' A n.txt' # a.txt clean, n.txt still -N
}

@test "a big hunk lists and applies in reasonable time" {
	seq 1 3000 | sed 's/^/big line /' >big.txt
	git add big.txt
	git commit -qm big
	sed -i 's/$/ CHANGED/' big.txt
	local tok start
	start=$SECONDS
	run git hunks list
	assert_success
	tok=$(token_of)
	run git hunks apply "$tok" big.txt:1
	assert_success
	echo "# 3000-line hunk: list + apply took $((SECONDS - start))s" >&3
	((SECONDS - start < 60))
}

# --- failure branches, with a fake git ---------------------------------------------------------

@test "fake git: no prompt within the timeout stops with git's output" {
	change_all
	local tok
	tok=$(list_token)
	fake_git silent
	export GIT_HUNKS_READ_TIMEOUT=1
	run "$HUNKS" apply "$tok" a.txt:1
	assert_failure 1
	assert_output --partial 'no prompt from git add -p for 1s'
	assert_output --partial 'some output, no prompt'
}

@test "fake git: a failing patch mode stops with git's message" {
	change_all
	local tok before
	tok=$(list_token)
	before=$(state)
	fake_git fail
	run "$HUNKS" apply "$tok" a.txt:1
	assert_failure 1
	assert_output --partial 'git add -p failed: fatal: simulated failure'
	assert_state "$before"
}

@test "fake git: an unknown prompt quits git and stops" {
	change_all
	local tok
	tok=$(list_token)
	fake_git odd-prompt
	run "$HUNKS" apply "$tok" a.txt:1
	assert_failure 1
	assert_output --partial 'unexpected prompt from git add -p: (1/1) Frobnicate this hunk'
}

@test "fake git: another file staged behind our back fails the check" {
	change_all
	local tok
	tok=$(list_token)
	fake_git also-stage
	run "$HUNKS" apply "$tok" a.txt:1
	assert_failure 1
	assert_output --partial 'CHECK FAILED: index changed for: a.txt, b.txt; expected: a.txt'
}

@test "fake git: a hunk the dry run saw but the real run did not fails the check" {
	change_all
	local tok
	tok=$(list_token)
	fake_git skip-second
	run "$HUNKS" apply "$tok" a.txt:1
	assert_failure 1
	assert_output --partial 'CHECK FAILED: git never offered a.txt:1'
}
