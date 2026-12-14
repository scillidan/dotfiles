#!/bin/sh
# Theme wrapper for WezTerm: it reads themes.toml itself, so this only reports.
#   --config (or no arguments)  print the mode, colour names and config path

set -eu

self=$0
case $self in */*) ;; *) self=$(command -v "$self") ;; esac
dir=$(CDPATH= cd -- "$(dirname -- "$self")" && pwd -P)
. "$dir/theme-shell.sh"

case ${1-} in
--config | "") exec "$themes_python" "$dir/lib/theme.py" config wezterm ;;
*)
    echo "wezterm-themes: only --config is supported" >&2
    exit 2
    ;;
esac
