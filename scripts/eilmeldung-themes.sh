#!/bin/sh
# Theme wrapper: launch eilmeldung with a config dir carrying this run's theme.
#   --theme system|dark|light   (default: system)
#   --config                    print the theme files and names, then exit
set -eu

self=$0
case $self in */*) ;; *) self=$(command -v "$self") ;; esac
dir=$(CDPATH= cd -- "$(dirname -- "$self")" && pwd -P)
. "$dir/lib/theme-shell.sh"

theme=system
while [ "$#" -gt 0 ]; do
    case $1 in
    --config) exec "$themes_python" "$dir/lib/themes.py" config eilmeldung ;;
    --theme) [ "$#" -ge 2 ] || { echo "eilmeldung-themes: --theme needs a value" >&2; exit 2; }; theme=$2; shift 2 ;;
    --theme=*) theme=${1#*=}; shift ;;
    *) break ;;
    esac
done

case $theme in
system | dark | light) ;;
*)
    echo "eilmeldung-themes: --theme must be system, dark or light" >&2
    exit 2
    ;;
esac

# The user's own -c wins; do not override their config.
for arg in "$@"; do
    case $arg in
    -c | --config-dir | --config-dir=*) exec eilmeldung "$@" ;;
    esac
done

overlay=$(themes eilmeldung --theme "$theme") || overlay=
if [ -n "$overlay" ]; then
    exec eilmeldung -c "$overlay" "$@"
fi
exec eilmeldung "$@"
