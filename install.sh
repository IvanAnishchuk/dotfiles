#!/bin/sh
# Bootstrap dotfiles and core CLI tools on devcontainers or fresh Linux hosts.
#
# Checks what is already on PATH (including tools baked into an image or added
# via `devcontainer up --additional-features`) before downloading anything into
# ~/.local, then links the dotfiles with rcm (`rcup -f`).
#
# Usage:
#   ./install.sh [--no-tools] [--tags "desktop openrc gpg"]

set -eu

RCM_VERSION="1.3.6"
NVIM_MIN_MAJOR=0
NVIM_MIN_MINOR=12
PREFIX="${DOTFILES_PREFIX:-$HOME/.local}"
APT_UPDATED=0
TMPDIR_WORK=""

log() {
	printf '[dotfiles] %s\n' "$*"
}

warn() {
	printf '[dotfiles] warning: %s\n' "$*" >&2
}

cleanup_tmp() {
	if [ -n "$TMPDIR_WORK" ] && [ -d "$TMPDIR_WORK" ]; then
		rm -rf "$TMPDIR_WORK"
	fi
}

make_tmp() {
	if [ -z "$TMPDIR_WORK" ]; then
		warn "internal error: TMPDIR_WORK not initialized"
		return 1
	fi
	mktemp -d "$TMPDIR_WORK/step.XXXXXX"
}

detect_os() {
	uname -s
}

detect_arch() {
	case "$(uname -m)" in
		x86_64|amd64) printf 'x86_64\n' ;;
		aarch64|arm64) printf 'aarch64\n' ;;
		*) return 1 ;;
	esac
}

detect_libc() {
	if [ -f /etc/alpine-release ]; then
		printf 'musl\n'
		return 0
	fi
	if command -v ldd >/dev/null 2>&1 && ldd --version 2>&1 | grep -qi musl; then
		printf 'musl\n'
		return 0
	fi
	printf 'glibc\n'
}

can_sudo() {
	if [ "$(id -u)" -eq 0 ]; then
		return 0
	fi
	command -v sudo >/dev/null 2>&1 && sudo -n true 2>/dev/null
}

run_as_root() {
	if [ "$(id -u)" -eq 0 ]; then
		"$@"
	else
		sudo -n "$@"
	fi
}

pkg_install() {
	if ! can_sudo; then
		return 1
	fi
	if command -v apt-get >/dev/null 2>&1; then
		if [ "$APT_UPDATED" -eq 0 ]; then
			run_as_root env DEBIAN_FRONTEND=noninteractive apt-get update -qq
			APT_UPDATED=1
		fi
		run_as_root env DEBIAN_FRONTEND=noninteractive apt-get install -y -qq --no-install-recommends "$@"
	elif command -v apk >/dev/null 2>&1; then
		run_as_root apk add --no-cache "$@"
	elif command -v dnf >/dev/null 2>&1; then
		run_as_root dnf install -y -q "$@"
	elif command -v yum >/dev/null 2>&1; then
		run_as_root yum install -y -q "$@"
	elif command -v pacman >/dev/null 2>&1; then
		run_as_root pacman -Sy --noconfirm --needed "$@"
	elif command -v zypper >/dev/null 2>&1; then
		run_as_root zypper --non-interactive install -y "$@"
	else
		return 1
	fi
}

ensure_downloader() {
	if command -v curl >/dev/null 2>&1 || command -v wget >/dev/null 2>&1; then
		return 0
	fi
	log "installing curl and ca-certificates"
	pkg_install curl ca-certificates tar gzip || {
		warn "neither curl nor wget is available and cannot install via package manager"
		return 1
	}
}

download() {
	url="$1"
	dest="$2"
	if command -v curl >/dev/null 2>&1; then
		curl -fsSL -o "$dest" "$url"
	elif command -v wget >/dev/null 2>&1; then
		wget -qO "$dest" "$url"
	else
		return 1
	fi
}

# Resolve latest GitHub release tag via HTTP redirect (avoids 60 req/hr API limit).
github_latest_tag() {
	repo="$1"
	url="https://github.com/${repo}/releases/latest"
	effective=""
	if command -v curl >/dev/null 2>&1; then
		effective="$(curl -fsSLI -o /dev/null -w '%{url_effective}' "$url")"
	elif command -v wget >/dev/null 2>&1; then
		effective="$(wget --spider -S "$url" 2>&1 | sed -n 's/^[[:space:]]*[Ll]ocation:[[:space:]]*//p' | tail -n 1 | tr -d '\r')"
	else
		return 1
	fi
	tag="${effective##*/tag/}"
	if [ -z "$tag" ] || [ "$tag" = "$effective" ]; then
		return 1
	fi
	printf '%s\n' "$tag"
}

extract_zip() {
	archive="$1"
	dest_dir="$2"
	mkdir -p "$dest_dir"
	if command -v unzip >/dev/null 2>&1; then
		unzip -qo "$archive" -d "$dest_dir"
	elif command -v busybox >/dev/null 2>&1 && busybox unzip -h >/dev/null 2>&1; then
		busybox unzip -qo "$archive" -d "$dest_dir"
	elif command -v python3 >/dev/null 2>&1; then
		python3 -m zipfile -e "$archive" "$dest_dir"
	elif command -v bsdtar >/dev/null 2>&1; then
		bsdtar -xf "$archive" -C "$dest_dir"
	elif pkg_install unzip; then
		unzip -qo "$archive" -d "$dest_dir"
	else
		return 1
	fi
}

nvim_version_ok() {
	bin="${1:-nvim}"
	if ! command -v "$bin" >/dev/null 2>&1; then
		return 1
	fi
	line="$("$bin" --version 2>/dev/null | head -n 1 || true)"
	ver="$(printf '%s\n' "$line" | sed -n 's/^NVIM v\([0-9][0-9]*\.[0-9][0-9]*\).*/\1/p')"
	if [ -z "$ver" ]; then
		return 1
	fi
	major="${ver%%.*}"
	minor="${ver#*.}"
	if [ "$major" -gt "$NVIM_MIN_MAJOR" ]; then
		return 0
	fi
	[ "$major" -eq "$NVIM_MIN_MAJOR" ] && [ "$minor" -ge "$NVIM_MIN_MINOR" ]
}

install_rcm() {
	if command -v rcup >/dev/null 2>&1; then
		return 0
	fi
	ensure_downloader || return 1
	log "installing rcm ${RCM_VERSION} into ${PREFIX}"
	work="$(make_tmp)"
	tarball="$work/rcm.tar.gz"
	download "https://thoughtbot.github.io/rcm/dist/rcm-${RCM_VERSION}.tar.gz" "$tarball"
	tar -xzf "$tarball" -C "$work"
	src="$work/rcm-${RCM_VERSION}"

	if command -v make >/dev/null 2>&1 && [ -x "$src/configure" ]; then
		(cd "$src" && ./configure --prefix="$PREFIX" >/dev/null && make install >/dev/null)
		return 0
	fi

	# rcm is pure POSIX sh — install directly when make is absent.
	mkdir -p "$PREFIX/bin" "$PREFIX/share/rcm"
	if [ -f "$src/share/rcm.sh.in" ]; then
		sed -e "s|@PACKAGE_VERSION@|${RCM_VERSION}|g" \
			-e "s|@VERSION@|${RCM_VERSION}|g" \
			"$src/share/rcm.sh.in" > "$PREFIX/share/rcm/rcm.sh"
	else
		cp "$src/share/rcm.sh" "$PREFIX/share/rcm/rcm.sh"
	fi
	for cmd in lsrc mkrc rcdn rcup; do
		if [ -f "$src/bin/${cmd}.in" ]; then
			sed -e "s|@SHELL@|/bin/sh|g" \
				-e "s|@SHARE@|${PREFIX}/share/rcm|g" \
				-e "s|@PACKAGE_VERSION@|${RCM_VERSION}|g" \
				"$src/bin/${cmd}.in" > "$PREFIX/bin/${cmd}"
		else
			cp "$src/bin/${cmd}" "$PREFIX/bin/${cmd}"
		fi
		chmod 755 "$PREFIX/bin/${cmd}"
	done
}

install_nvim() {
	if nvim_version_ok; then
		return 0
	fi
	libc="$(detect_libc)"
	if [ "$libc" = "musl" ]; then
		if pkg_install neovim; then
			if ! nvim_version_ok; then
				warn "installed neovim is older than ${NVIM_MIN_MAJOR}.${NVIM_MIN_MINOR}; vim.pack config requires >= ${NVIM_MIN_MAJOR}.${NVIM_MIN_MINOR}"
			fi
			return 0
		fi
		warn "skipping neovim on musl without root/apk"
		return 0
	fi

	arch="$(detect_arch)" || { warn "unsupported arch for neovim"; return 0; }
	case "$arch" in
		x86_64) nvim_arch="x86_64" ;;
		aarch64) nvim_arch="arm64" ;;
	esac

	ensure_downloader || return 0
	log "installing neovim (latest) into ${PREFIX}/opt/nvim"
	work="$(make_tmp)"
	tarball="$work/nvim.tar.gz"
	download "https://github.com/neovim/neovim/releases/latest/download/nvim-linux-${nvim_arch}.tar.gz" "$tarball"
	tar -xzf "$tarball" -C "$work"
	mkdir -p "$PREFIX/opt" "$PREFIX/bin"
	rm -rf "$PREFIX/opt/nvim"
	mv "$work/nvim-linux-${nvim_arch}" "$PREFIX/opt/nvim"
	ln -sf "../opt/nvim/bin/nvim" "$PREFIX/bin/nvim"
}

install_rg() {
	if command -v rg >/dev/null 2>&1; then
		return 0
	fi
	arch="$(detect_arch)" || { warn "unsupported arch for ripgrep"; return 0; }
	libc="$(detect_libc)"
	if [ "$arch" = "aarch64" ] && [ "$libc" = "musl" ]; then
		pkg_install ripgrep || warn "skipping ripgrep on musl aarch64 without root/apk"
		return 0
	fi

	ensure_downloader || return 0
	tag="$(github_latest_tag BurntSushi/ripgrep)" || { warn "failed to resolve latest ripgrep release"; return 0; }
	ver="${tag#v}"
	case "$arch" in
		x86_64) target="x86_64-unknown-linux-musl" ;;
		aarch64) target="aarch64-unknown-linux-gnu" ;;
	esac
	log "installing ripgrep ${ver} into ${PREFIX}/bin"
	work="$(make_tmp)"
	tarball="$work/rg.tar.gz"
	download "https://github.com/BurntSushi/ripgrep/releases/download/${tag}/ripgrep-${ver}-${target}.tar.gz" "$tarball"
	tar -xzf "$tarball" -C "$work"
	mkdir -p "$PREFIX/bin"
	cp "$work/ripgrep-${ver}-${target}/rg" "$PREFIX/bin/rg"
	chmod 755 "$PREFIX/bin/rg"
}

install_fzf() {
	if command -v fzf >/dev/null 2>&1; then
		return 0
	fi
	arch="$(detect_arch)" || { warn "unsupported arch for fzf"; return 0; }
	case "$arch" in
		x86_64) go_arch="amd64" ;;
		aarch64) go_arch="arm64" ;;
	esac

	ensure_downloader || return 0
	tag="$(github_latest_tag junegunn/fzf)" || { warn "failed to resolve latest fzf release"; return 0; }
	ver="${tag#v}"
	log "installing fzf ${ver} into ${PREFIX}/bin"
	work="$(make_tmp)"
	tarball="$work/fzf.tar.gz"
	download "https://github.com/junegunn/fzf/releases/download/${tag}/fzf-${ver}-linux_${go_arch}.tar.gz" "$tarball"
	tar -xzf "$tarball" -C "$work"
	mkdir -p "$PREFIX/bin"
	cp "$work/fzf" "$PREFIX/bin/fzf"
	chmod 755 "$PREFIX/bin/fzf"
}

install_tree_sitter() {
	if command -v tree-sitter >/dev/null 2>&1; then
		return 0
	fi
	libc="$(detect_libc)"
	if [ "$libc" = "musl" ]; then
		pkg_install tree-sitter-cli || warn "skipping tree-sitter CLI on musl without root/apk"
		return 0
	fi

	arch="$(detect_arch)" || { warn "unsupported arch for tree-sitter"; return 0; }
	case "$arch" in
		x86_64) ts_arch="x64" ;;
		aarch64) ts_arch="arm64" ;;
	esac

	ensure_downloader || return 0
	log "installing tree-sitter CLI (latest) into ${PREFIX}/bin"
	work="$(make_tmp)"
	zipfile="$work/tree-sitter.zip"
	gzfile="$work/tree-sitter.gz"
	mkdir -p "$PREFIX/bin"
	if download "https://github.com/tree-sitter/tree-sitter/releases/latest/download/tree-sitter-cli-linux-${ts_arch}.zip" "$zipfile" 2>/dev/null; then
		if extract_zip "$zipfile" "$work/out"; then
			cp "$work/out/tree-sitter" "$PREFIX/bin/tree-sitter"
			chmod 755 "$PREFIX/bin/tree-sitter"
			return 0
		fi
		warn "downloaded tree-sitter zip but no unzip/python3/bsdtar found to extract it"
		return 0
	fi
	if download "https://github.com/tree-sitter/tree-sitter/releases/latest/download/tree-sitter-linux-${ts_arch}.gz" "$gzfile" 2>/dev/null; then
		gzip -dc "$gzfile" > "$PREFIX/bin/tree-sitter"
		chmod 755 "$PREFIX/bin/tree-sitter"
		return 0
	fi
	warn "failed to download tree-sitter CLI release"
}

install_tmux() {
	if command -v tmux >/dev/null 2>&1; then
		return 0
	fi
	if pkg_install tmux; then
		return 0
	fi
	warn "tmux not installed (no root/sudo or unsupported package manager)"
}

install_tools() {
	if [ "$(detect_os)" != "Linux" ]; then
		warn "tool auto-install only supports Linux; skipping tool installs"
		return 0
	fi
	install_rcm
	install_nvim || warn "neovim install failed; continuing"
	install_rg || warn "ripgrep install failed; continuing"
	install_fzf || warn "fzf install failed; continuing"
	install_tree_sitter || warn "tree-sitter install failed; continuing"
	install_tmux || warn "tmux install failed; continuing"
}

fix_volume_ownership() {
	# Mounting a named Docker volume under ~/.local/share/nvim (or ~/.local/state/nvim)
	# causes Docker to create the mountpoint AND any missing parent directories under
	# ~/.local owned by root:root, blocking non-root writes and mkdir -p ~/.local/bin.
	for dir in \
		"$HOME/.local" \
		"$PREFIX" \
		"${XDG_DATA_HOME:-$HOME/.local/share}" \
		"${XDG_STATE_HOME:-$HOME/.local/state}" \
		"${XDG_DATA_HOME:-$HOME/.local/share}/nvim" \
		"${XDG_STATE_HOME:-$HOME/.local/state}/nvim"; do
		if [ -d "$dir" ] && [ ! -w "$dir" ]; then
			if can_sudo; then
				log "fixing ownership of ${dir}"
				run_as_root chown "$(id -u):$(id -g)" "$dir"
			else
				warn "${dir} is not writable and cannot chown without root/sudo"
			fi
		fi
	done
}

run_rcup() {
	dotfiles_dir="$1"
	extra_tags="$2"

	if [ -r "$HOME/.rcrc" ]; then
		rcrc_file="$HOME/.rcrc"
	else
		short_host="$(hostname -s 2>/dev/null || hostname 2>/dev/null || true)"
		if [ -n "$short_host" ] && [ -r "$dotfiles_dir/host-${short_host}/rcrc" ]; then
			rcrc_file="$dotfiles_dir/host-${short_host}/rcrc"
		else
			rcrc_file="$dotfiles_dir/rcrc"
		fi
	fi

	set -- -f
	if [ "$dotfiles_dir" != "$HOME/dotfiles" ]; then
		set -- "$@" -d "$dotfiles_dir"
	fi
	for tag in $extra_tags; do
		set -- "$@" -t "$tag"
	done

	log "linking dotfiles with rcup (RCRC=${rcrc_file})"
	env RCRC="$rcrc_file" rcup "$@"
}

usage() {
	cat <<'EOF'
Usage: ./install.sh [--no-tools] [--tags "tag1 tag2"]

Ensures rcm, neovim (>= 0.12), ripgrep, fzf, tree-sitter CLI, and tmux (when
root/sudo is available) are installed, then links dotfiles via rcup -f.
EOF
}

main() {
	do_tools=1
	extra_tags=""
	while [ "$#" -gt 0 ]; do
		case "$1" in
			--no-tools) do_tools=0 ;;
			--tags)
				shift
				[ "$#" -gt 0 ] || { warn "--tags requires an argument"; exit 2; }
				extra_tags="$1"
				;;
			-h|--help)
				usage
				exit 0
				;;
			*)
				warn "unknown option: $1"
				usage >&2
				exit 2
				;;
		esac
		shift
	done

	dotfiles_dir="$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)"
	TMPDIR_WORK="$(mktemp -d)"
	trap cleanup_tmp EXIT HUP INT TERM
	fix_volume_ownership
	mkdir -p "$PREFIX/bin"
	case ":$PATH:" in
		*":$PREFIX/bin:"*) ;;
		*) PATH="$PREFIX/bin:$PATH"; export PATH ;;
	esac

	if [ "$do_tools" -eq 1 ]; then
		install_tools
	fi
	run_rcup "$dotfiles_dir" "$extra_tags"
}

if [ "${INSTALL_SH_SOURCED:-0}" != "1" ]; then
	main "$@"
fi
