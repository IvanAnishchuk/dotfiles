# shellcheck shell=bash disable=SC2154 # bats sets $output and $status

BATS_LIB_PATH="${BATS_LIB_PATH:+$BATS_LIB_PATH:}/usr/share"
bats_load_library bats-support
bats_load_library bats-assert

REPO_ROOT=$(cd "$BATS_TEST_DIRNAME/.." && pwd)

setup() {
	# shellcheck disable=SC2034,SC1091 source=../install.sh
	INSTALL_SH_SOURCED=1 . "$REPO_ROOT/install.sh"
}

@test "nvim_version_ok accepts >= 0.12 and rejects older" {
	local fake_bin="$BATS_TEST_TMPDIR/bin"
	mkdir -p "$fake_bin"

	printf '#!/bin/sh\necho "NVIM v0.11.9"\n' >"$fake_bin/nvim-old"
	printf '#!/bin/sh\necho "NVIM v0.12.0"\n' >"$fake_bin/nvim-012"
	printf '#!/bin/sh\necho "NVIM v0.12.1-dev-123+gabcdef"\n' >"$fake_bin/nvim-dev"
	printf '#!/bin/sh\necho "NVIM v1.0.0"\n' >"$fake_bin/nvim-100"
	chmod +x "$fake_bin"/nvim-*

	run nvim_version_ok "$fake_bin/nvim-old"
	assert_failure

	run nvim_version_ok "$fake_bin/nvim-012"
	assert_success

	run nvim_version_ok "$fake_bin/nvim-dev"
	assert_success

	run nvim_version_ok "$fake_bin/nvim-100"
	assert_success

	run nvim_version_ok "$fake_bin/nonexistent"
	assert_failure
}

@test "lsrc universal (no tags, unknown host) excludes desktop, gpg, openrc, host-g94, and install.sh" {
	run env RCRC="$REPO_ROOT/rcrc" lsrc -d "$REPO_ROOT" -B container-host
	assert_success

	assert_line --partial "/.bashrc:$REPO_ROOT/bashrc"
	assert_line --partial "/.config/nvim/init.lua:$REPO_ROOT/config/nvim/init.lua"
	assert_line --partial "/.config/git/config:$REPO_ROOT/config/git/config"
	assert_line --partial "/.tmux.conf:$REPO_ROOT/tmux.conf"
	assert_line --partial "/.bin/git-hunks:$REPO_ROOT/bin/git-hunks"
	assert_line --partial "/.ssh/config:$REPO_ROOT/ssh/config"

	refute_output --partial "install.sh"
	refute_output --partial "gnupg"
	refute_output --partial "ghostty"
	refute_output --partial "config/rc"
	refute_output --partial "gsd-xsettings-xwayland"
	refute_output --partial "mpd.conf"
	refute_output --partial "fonts"
	refute_output --partial "gradle"
}

@test "lsrc with host-g94/rcrc activates desktop, openrc, gpg tags and desktop gpg-agent beats gpg" {
	run env RCRC="$REPO_ROOT/host-g94/rcrc" lsrc -d "$REPO_ROOT" -B g94
	assert_success

	assert_line --partial "/.rcrc:$REPO_ROOT/host-g94/rcrc"
	assert_line --partial "/.config/mpd/mpd.conf:$REPO_ROOT/host-g94/config/mpd/mpd.conf"
	assert_line --partial "/.gradle/gradle.properties:$REPO_ROOT/host-g94/gradle/gradle.properties"
	assert_line --partial "/.config/ghostty/config.ghostty:$REPO_ROOT/tag-desktop/config/ghostty/config.ghostty"
	assert_line --partial "/.gnupg/gpg-agent.conf:$REPO_ROOT/tag-desktop/gnupg/gpg-agent.conf"
	assert_line --partial "/.gnupg/gpg.conf:$REPO_ROOT/tag-gpg/gnupg/gpg.conf"
	assert_line --partial "/.gnupg/dirmngr.conf:$REPO_ROOT/tag-gpg/gnupg/dirmngr.conf"
	assert_line --partial "/.config/rc/init.d/dbus:$REPO_ROOT/tag-openrc/config/rc/init.d/dbus"
	assert_line --partial "/.bin/gsd-xsettings-xwayland:$REPO_ROOT/tag-openrc/bin/gsd-xsettings-xwayland"
	refute_output --partial "tag-gpg/gnupg/gpg-agent.conf"
}

@test "lsrc with tag-gpg alone links headless gpg-agent.conf without pinentry-gnome3" {
	run env RCRC="$REPO_ROOT/rcrc" lsrc -d "$REPO_ROOT" -B headless -t gpg
	assert_success

	assert_line --partial "/.gnupg/gpg-agent.conf:$REPO_ROOT/tag-gpg/gnupg/gpg-agent.conf"
	assert_line --partial "/.gnupg/gpg.conf:$REPO_ROOT/tag-gpg/gnupg/gpg.conf"
	refute_output --partial "tag-desktop"
}

@test "install.sh --no-tools overwrites existing .bashrc non-interactively and links universal set" {
	local fake_home="$BATS_TEST_TMPDIR/home"
	mkdir -p "$fake_home"
	printf '# stock container bashrc\n' >"$fake_home/.bashrc"

	# Skip nvim plugin download in post-up by masking nvim with a no-op stub
	local stub_bin="$BATS_TEST_TMPDIR/stub-bin"
	mkdir -p "$stub_bin"
	printf '#!/bin/sh\nexit 0\n' >"$stub_bin/nvim"
	chmod +x "$stub_bin/nvim"

	run env HOME="$fake_home" PATH="$stub_bin:$PATH" "$REPO_ROOT/install.sh" --no-tools
	assert_success

	assert [ -L "$fake_home/.bashrc" ]
	assert_equal "$(readlink "$fake_home/.bashrc")" "$REPO_ROOT/bashrc"
	assert [ -L "$fake_home/.config/nvim/init.lua" ]
	assert [ -f "$fake_home/.psqlrc.local" ]
	assert [ ! -e "$fake_home/.gnupg" ]
	assert [ ! -e "$fake_home/.config/ghostty" ]
	assert [ ! -e "$fake_home/.config/rc" ]
	assert [ ! -e "$fake_home/.install.sh" ]
}
