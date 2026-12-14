#!/usr/bin/env bats
# Unit tests: single functions of bin/git-hunks, sourced (main does not run).

setup() {
	load helpers
	common_setup
	# shellcheck source-path=SCRIPTDIR/../bin source=git-hunks
	source "$HUNKS"
}

# --- header_path ------------------------------------------------------------------

@test "header_path: plain path" {
	run header_path 'diff --git a/src/a.c b/src/a.c'
	assert_success
	assert_output 'src/a.c'
}

@test "header_path: path with spaces" {
	run header_path 'diff --git a/d e.txt b/d e.txt'
	assert_output 'd e.txt'
}

@test "header_path: path that contains ' b/'" {
	run header_path 'diff --git a/x b/y b/x b/y'
	assert_success
	assert_output 'x b/y'
}

@test "header_path: quoted path, kept quoted" {
	run header_path 'diff --git "a/q\"x.txt" "b/q\"x.txt"'
	assert_success
	assert_output '"q\"x.txt"'
}

@test "header_path: quoted path with an escaped newline and a space" {
	run header_path 'diff --git "a/new\nline b/x" "b/new\nline b/x"'
	assert_success
	assert_output '"new\nline b/x"'
}

@test "header_path: neither plain nor quoted fails" {
	run header_path 'diff --git x y'
	assert_failure
}

@test "header_path: two different paths fail" {
	run header_path 'diff --git a/old b/new'
	assert_failure
}

# --- quote_path and canonical_ref -------------------------------------------------------

@test "quote_path: the same form as git's, for every kind of name" {
	nasty_files
	local -a raw=() quoted=()
	local p i
	while IFS= read -r -d '' p; do raw+=("$p"); done < <(git ls-files -z)
	mapfile -t quoted < <(git -c core.quotePath=false ls-files)
	assert_equal "${#raw[@]}" "${#quoted[@]}"
	for i in "${!raw[@]}"; do
		quote_path "${raw[i]}"
		assert_equal "$QUOTED" "${quoted[i]}"
	done
}

@test "quote_path: plain and non-ASCII names stay as they are" {
	quote_path 'dir/plain name.txt'
	assert_equal "$QUOTED" 'dir/plain name.txt'
	quote_path 'ünï.txt'
	assert_equal "$QUOTED" 'ünï.txt'
}

@test "canonical_ref: quotes a raw path, keeps a quoted one" {
	canonical_ref 'q"x.txt:2'
	assert_equal "$QUOTED" '"q\"x.txt":2'
	canonical_ref '"q\"x.txt":2'
	assert_equal "$QUOTED" '"q\"x.txt":2'
	canonical_ref 'a:b.txt:3'
	assert_equal "$QUOTED" 'a:b.txt:3'
	canonical_ref $'tab\there.txt:1'
	assert_equal "$QUOTED" '"tab\there.txt":1'
}

# --- prompt patterns ------------------------------------------------------------------

@test "ANY_PROMPT_RE: matches git's prompts" {
	[[ '(1/2) Stage this hunk [y,n,q,a,d,e,p,P,?]?' =~ $ANY_PROMPT_RE ]]
	[[ 'Your edited hunk does not apply. Edit again (saying "no" discards!) [y/n]?' =~ $ANY_PROMPT_RE ]]
}

@test "ANY_PROMPT_RE: hunk lines are never prompts" {
	local line
	for line in '+x = a[i]?' ' x = a[i]?' '-x = a[i]?' '@@ -1 +1 @@ f[x]?' '\ odd[x]?'; do
		if [[ $line =~ $ANY_PROMPT_RE ]]; then
			fail "taken for a prompt: $line"
		fi
	done
}

@test "HUNK_PROMPT_RE: captures number, count, verb, kind and keys" {
	[[ '(3/7) Stash mode change [y,n,q,a,d,?]?' =~ $HUNK_PROMPT_RE ]]
	assert_equal "${BASH_REMATCH[1]}" 3
	assert_equal "${BASH_REMATCH[2]}" 7
	assert_equal "${BASH_REMATCH[3]}" Stash
	assert_equal "${BASH_REMATCH[4]}" 'mode change'
	assert_equal "${BASH_REMATCH[5]}" 'y,n,q,a,d,?'
}

@test "HUNK_PROMPT_RE: every kind git asks about" {
	local kind
	for kind in 'this hunk' 'mode change' deletion addition; do
		[[ "(1/1) Stage $kind [y,n]?" =~ $HUNK_PROMPT_RE ]] || fail "not matched: $kind"
	done
}

@test "HUNK_PROMPT_RE: rejects other questions" {
	if [[ '(1/1) Stage this hunk?' =~ $HUNK_PROMPT_RE ]]; then fail 'matched without keys'; fi
	if [[ 'Stage this hunk [y,n]?' =~ $HUNK_PROMPT_RE ]]; then fail 'matched without a number'; fi
}

# --- hunk_from_input -----------------------------------------------------------------

@test "hunk_from_input: drops list's lines and the diff header" {
	run hunk_from_input <<'EOF'
=== a.txt:1/1 (this hunk)
diff --git a/a.txt b/a.txt
index 1111111..2222222 100644
--- a/a.txt
+++ b/a.txt
@@ -1,2 +1,2 @@
 keep
-old
+new
token 0123456789ab
EOF
	assert_output $'@@ -1,2 +1,2 @@\n keep\n-old\n+new'
}

@test "hunk_from_input: stops at the next hunk's === line" {
	run hunk_from_input <<'EOF'
@@ -1 +1 @@
-a
+b
=== a.txt:2/2 (this hunk)
@@ -9 +9 @@
-c
+d
EOF
	assert_output $'@@ -1 +1 @@\n-a\n+b'
}

@test "hunk_from_input: keeps empty lines and no-newline markers" {
	run hunk_from_input <<'EOF'
@@ -1,3 +1,3 @@
 a

-b
\ No newline at end of file
+c
EOF
	assert_output $'@@ -1,3 +1,3 @@\n a\n\n-b\n\\ No newline at end of file\n+c'
}

@test "hunk_from_input: nothing without an @@ line" {
	run hunk_from_input <<<'just text'
	assert_output ''
}

# --- changed_paths -----------------------------------------------------------------------

@test "changed_paths: paths whose lines differ, once each" {
	local before after
	before=$'100644 aaa 0\ta.txt\n100644 bbb 0\tb c.txt\n100644 ccc 0\tsame.txt'
	after=$'100644 xxx 0\ta.txt\n100644 ccc 0\tsame.txt\n100644 ddd 0\tnew.txt'
	run changed_paths "$before" "$after"
	assert_output $'a.txt\nb c.txt\nnew.txt'
}

# --- worktree_of ----------------------------------------------------------------------------

# id_git_records <path>: the blob id git add records for the file.
id_git_records() {
	git add -- "$1"
	git ls-files -s -- "$1" | cut -d' ' -f2
}

@test "worktree_of: regular and executable files, as git add records them" {
	set_repo
	printf 'x\n' >plain.txt
	printf '#!/bin/sh\n' >run.sh
	chmod +x run.sh
	run worktree_of plain.txt run.sh
	assert_line --index 0 "100644 $(id_git_records plain.txt)"$'\t'plain.txt
	assert_line --index 1 "100755 $(id_git_records run.sh)"$'\t'run.sh
}

@test "worktree_of: a symlink is its target text, as git add records it" {
	set_repo
	ln -s some/target link
	run worktree_of link
	assert_output "120000 $(id_git_records link)"$'\t'link
}

@test "worktree_of: deleted file and directory" {
	set_repo
	mkdir dir
	run worktree_of gone.txt dir
	assert_line --index 0 $'deleted\tgone.txt'
	assert_line --index 1 $'dir\tdir'
}

@test "worktree_of: a submodule is the commit checked out in it" {
	add_submodule sub
	submodule_commit sub
	set_repo
	run worktree_of sub
	assert_output "160000 $(git -C sub rev-parse HEAD)"$'\t'sub
}

@test "worktree_of: names git quotes, hashed as git add records them" {
	set_repo
	local -a names=('q"x.txt' $'new\nline.txt' '"starts.txt' 'back\slash.txt')
	local p
	for p in "${names[@]}"; do
		printf 'content of %s\n' "$p" >"$p"
	done
	run worktree_of "${names[@]}"
	assert_success
	local i=0
	for p in "${names[@]}"; do
		quote_path "$p"
		assert_line --index "$i" "100644 $(id_git_records "$p")"$'\t'"$QUOTED"
		i=$((i + 1))
	done
}

@test "worktree_of: an uninitialised submodule is a plain directory" {
	add_submodule sub
	rm -rf sub
	mkdir sub
	set_repo
	run worktree_of sub
	assert_output $'dir\tsub'
}

@test "worktree_of: CRLF under core.autocrlf=input, as git add records it" {
	set_repo
	git config core.autocrlf input
	printf 'one\r\ntwo\r\n' >crlf.txt
	run worktree_of crlf.txt
	assert_output "100644 $(id_git_records crlf.txt)"$'\t'crlf.txt
}

@test "worktree_of: paths are relative to the top, from a subdirectory too" {
	mkdir sub
	printf 'x\n' >sub/f.txt
	cd sub
	set_repo
	run worktree_of sub/f.txt
	assert_output --partial $'\tsub/f.txt'
	refute_output --partial deleted
}

# --- token -------------------------------------------------------------------------------------

@test "token: the same state gives the same token" {
	base_fixture
	change_all
	set_repo
	set_field stage
	local t1 t2
	t1=$(token)
	t2=$(token)
	assert_equal "$t1" "$t2"
	[[ $t1 =~ ^[0-9a-f]{12}$ ]]
}

@test "token: ignores an index refresh that only updates file times" {
	base_fixture
	change_all
	set_repo
	set_field stage
	local t1
	t1=$(token)
	touch a.txt b.txt
	git status >/dev/null # rewrites the index's stat data
	assert_equal "$(token)" "$t1"
}

@test "token: changes with the worktree, the index, HEAD, field, directory and pathspec" {
	base_fixture
	change_all
	set_repo
	set_field stage
	local t
	t=$(token)

	echo more >>b.txt
	[[ $(token) != "$t" ]] || fail 'worktree edit not seen'
	git checkout -q -- b.txt
	printf 'b one\nb two CHANGED\n' >b.txt
	assert_equal "$(token)" "$t"

	git add b.txt
	[[ $(token) != "$t" ]] || fail 'index change not seen'
	git reset -q -- b.txt
	assert_equal "$(token)" "$t"

	chmod -x s.sh
	[[ $(token) != "$t" ]] || fail 'mode change not seen'
	chmod +x s.sh

	set_field unstage
	[[ $(token) != "$t" ]] || fail 'field not seen'
	set_field stage

	[[ $(token a.txt) != "$t" ]] || fail 'pathspec not seen'

	PREFIX=sub/
	[[ $(token) != "$t" ]] || fail 'directory not seen'
	PREFIX=

	git commit -qam more
	[[ $(token) != "$t" ]] || fail 'HEAD not seen'
}
