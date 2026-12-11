#!/bin/sh
# Theme wrapper: apply / cycle / set for the WezTerm key and its status trigger.
# Arguments are passed to lib/themes.py unchanged:
#   wezterm-themes.sh apply [--observed dark|light]
#   wezterm-themes.sh cycle
#   wezterm-themes.sh set system|dark|light
set -eu

self=$0
case $self in */*) ;; *) self=$(command -v "$self") ;; esac
dir=$(CDPATH= cd -- "$(dirname -- "$self")" && pwd -P)
. "$dir/lib/theme-shell.sh"

exec "$themes_python" "$dir/lib/themes.py" "$@"
