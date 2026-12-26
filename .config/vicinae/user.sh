#!/bin/sh
set -eu
cd "$(dirname "$0")"
API="https://api.vicinae.com/v1/store"

die() {
	echo "$*" >&2
	exit 1
}

norm_id() {
	id="$1"
	case "$id" in
	*://www.vicinae.com/extensions/* | *://vicinae.com/extensions/*)
		id="${id##*/extensions/}"
		;;
	*://api.vicinae.com/v1/store/*)
		id="${id##*/v1/store/}"
		;;
	esac
	case "$id" in
	*/download) id="${id%/download}" ;;
	esac
	while [ "${id%/}" != "$id" ]; do
		id="${id%/}"
	done
	printf '%s\n' "$id"
}

id_of() {
	id="$(norm_id "$1")"
	case "$id" in
	?*/?*) ;;
	*) die "invalid store entry: $1" ;;
	esac
	case "$id" in
	*/*/* | *//* | *..* | *[!A-Za-z0-9_./-]*) die "invalid store entry: $1" ;;
	esac
	printf '%s\n' "$id"
}

entries() {
	for src in $lists; do
		[ -f "$src" ] || continue
		awk '{ sub(/\r$/, ""); gsub(/^[ \t]+|[ \t]+$/, "") }
			$0 != "" && $0 !~ /^#/ { print }' "$src"
	done | awk '!seen[$0]++'
}

ext_dir() {
	case "${1:-}" in
	win)
		[ -n "${LOCALAPPDATA:-}" ] && command -v cygpath >/dev/null 2>&1 ||
			die 'the Windows extension dir is unavailable'
		cygpath -u "$LOCALAPPDATA/vicinae/data/extensions"
		;;
	linux | mac)
		printf '%s\n' "${XDG_DATA_HOME:-$HOME/.local/share}/vicinae/extensions"
		;;
	*)
		if [ -n "${LOCALAPPDATA:-}" ] && command -v cygpath >/dev/null 2>&1; then
			cygpath -u "$LOCALAPPDATA/vicinae/data/extensions"
		else
			printf '%s\n' "${XDG_DATA_HOME:-$HOME/.local/share}/vicinae/extensions"
		fi
		;;
	esac
}

action="${1:-}"
shift || true
platform=""
names=""
for arg in "$@"; do
	case "$arg" in
	-a | --all)
		[ -z "$platform" ] || die "one selection flag at a time: --$platform $arg"
		platform=all
		;;
	--win | --linux | --mac)
		[ -z "$platform" ] || die "one selection flag at a time: --$platform $arg"
		platform="${arg#--}"
		;;
	-*) die "unknown flag: $arg" ;;
	*) names="$names $arg" ;;
	esac
done
[ "$platform" != all ] || platform=""

lists=""
[ ! -f user.txt ] || lists="user.txt"
if [ -n "$platform" ] && [ -f "user.$platform.txt" ]; then
	lists="$lists user.$platform.txt"
fi
[ -n "$lists" ] || die 'user.txt not found'
ext="$(ext_dir "$platform")"

selected=""
if [ -n "$names" ]; then
	for arg in $names; do
		selected="$selected $(id_of "$arg")"
	done
else
	for entry in $(entries); do
		selected="$selected $(id_of "$entry")"
	done
fi
[ -n "$selected" ] || die 'no extensions selected'

case "$action" in
install)
	mkdir -p "$ext"
	failed=""
	for id in $selected; do
		name="${id##*/}"
		tmp="$ext/.$name.tmp"
		echo "sync: $id"
		rm -rf "$tmp"
		mkdir -p "$tmp"
		if ! curl -fsSL "$API/$id/download" -o "$tmp/bundle.zip"; then
			echo "FAILED: $id" >&2
			rm -rf "$tmp"
			failed=1
			continue
		fi
		if ! unzip -oq "$tmp/bundle.zip" -d "$tmp/unpack"; then
			echo "FAILED: $id (invalid bundle)" >&2
			rm -rf "$tmp"
			failed=1
			continue
		fi
		src="$tmp/unpack"
		root="$(ls -A "$src")"
		if [ -d "$src/$root" ]; then
			src="$src/$root"
		fi
		rm -rf "$ext/$name"
		mv "$src" "$ext/$name"
		rm -rf "$tmp"
		echo "installed: $name"
	done
	[ -z "$failed" ] || exit 1
	echo 'restart Vicinae to pick up changes'
	;;
uninstall)
	for id in $selected; do
		name="${id##*/}"
		rm -rf "$ext/$name" "$ext/.$name.tmp"
		echo "removed: $name"
	done
	echo 'restart Vicinae to pick up changes'
	;;
*) die 'usage: user.sh install [--all|--win|--linux|--mac] | uninstall [--all|--win|--linux|--mac]' ;;
esac
