#!/bin/sh
set -eu
cd "$(dirname "$0")"

die() {
	echo "$*" >&2
	exit 1
}

entries() {
	awk '{ sub(/\r$/, ""); gsub(/^[ \t]+|[ \t]+$/, "") }
		$0 != "" && $0 !~ /^#/ { print }' user.txt | awk '!seen[$0]++'
}

valid_name() {
	case "$1" in
	'' | . | .. | */* | *\\* | *[!A-Za-z0-9_.-]*) return 1 ;;
	esac
	return 0
}

selected() {
	if [ "$#" -eq 0 ] || { [ "$#" -eq 1 ] && [ "$1" = "--all" ]; }; then
		entries
		return
	fi
	for arg in "$@"; do
		[ "$arg" != "--all" ] || die '--all cannot be combined with plugin names'
		printf '%s\n' "$arg"
	done
}

action="${1:-}"
shift || true
case "$action" in
install)
	[ -f user.txt ] || die 'user.txt not found'
	names="$(selected "$@")"
	[ -n "$names" ] || die 'user.txt lists no plugins'
	failed=""
	for arg in $names; do
		name="${arg##*/}"
		valid_name "$name" || die "invalid plugin: $arg"
		script="scripts/install-$name.sh"
		[ -f "$script" ] || die "no install script for plugin: $name"
		if ! bash "$script"; then
			failed=1
		fi
	done
	[ -z "$failed" ] || exit 1
	;;
uninstall)
	names=""
	if [ "$#" -eq 0 ] || { [ "$#" -eq 1 ] && [ "$1" = "--all" ]; }; then
		for script in scripts/install-*.sh; do
			[ -f "$script" ] || continue
			name="${script##*/}"
			name="${name#install-}"
			name="${name%.sh}"
			valid_name "$name" && names="$names $name"
		done
	else
		for arg in "$@"; do
			[ "$arg" != "--all" ] || die '--all cannot be combined with plugin names'
			name="${arg##*/}"
			valid_name "$name" || die "invalid plugin: $arg"
			names="$names $name"
		done
	fi
	for name in $names; do
		rm -f "plugins/$name.wasm" "plugins/$name.wasm.version" "plugins/$name.wasm.tmp"
		echo "removed: $name"
	done
	;;
*) die 'usage: user.sh install [--all|<pkg>...] | uninstall [--all|<pkg>...]' ;;
esac
