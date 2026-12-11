#!/bin/sh
# Theme wrapper for WezTerm: WezTerm itself reads data/state and calls this for
# cycle/apply. There is no --theme here; editing data/themes.toml is the switch.
#   --config                    print the theme names and state paths, then exit
set -eu

self=$0
case $self in */*) ;; *) self=$(command -v "$self") ;; esac
dir=$(CDPATH= cd -- "$(dirname -- "$self")" && pwd -P)
. "$dir/lib/theme-shell.sh"

case ${1-} in
--config) exec "$themes_python" "$dir/lib/themes.py" config wezterm ;;
esac

exec "$themes_python" "$dir/lib/themes.py" "$@"
