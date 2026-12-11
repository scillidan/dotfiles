#!/usr/bin/env bash

y() {
	local tmp="$(mktemp -t "yazi-cwd.XXXXXX")" cwd
	# yazi-themes.sh is on PATH.
	yazi-themes.sh "$@" --cwd-file="$tmp"
	IFS= read -r -d '' cwd < "$tmp"
	[ -n "$cwd" ] && [ "$cwd" != "$PWD" ] && builtin cd -- "$cwd"
	rm -f -- "$tmp"
}
