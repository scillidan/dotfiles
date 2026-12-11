#!/usr/bin/env bash

y() {
	local tmp="$(mktemp -t "yazi-cwd.XXXXXX")" cwd
	# Theme switching lives in yazi-themes.sh next to this file.
	"$(dirname -- "$0")/yazi-themes.sh" "$@" --cwd-file="$tmp"
	IFS= read -r -d '' cwd < "$tmp"
	[ -n "$cwd" ] && [ "$cwd" != "$PWD" ] && builtin cd -- "$cwd"
	rm -f -- "$tmp"
}
