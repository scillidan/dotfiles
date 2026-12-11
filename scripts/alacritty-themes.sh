#!/bin/sh
# Theme wrapper: launch Alacritty importing the theme for the current look.
# Works on Linux and on Windows from Git for Windows' Git Bash.
set -eu

self=$0
case $self in */*) ;; *) self=$(command -v "$self") ;; esac
dir=$(CDPATH= cd -- "$(dirname -- "$self")" && pwd -P)
. "$dir/lib/theme-shell.sh"

theme=$(themes alacritty)
config=${ALACRITTY_CONFIG:-$dir/../.config/alacritty/alacritty.toml}

exec alacritty \
    --config-file "$config" \
    --option="general.import=['$theme']" \
    "$@"
