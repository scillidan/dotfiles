#!/bin/sh
# Theme wrapper: give Yazi the flavour for this run, then launch.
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
    --config) exec "$themes_python" "$dir/lib/themes.py" config yazi ;;
    --theme) [ "$#" -ge 2 ] || { echo "yazi-themes: --theme needs a value" >&2; exit 2; }; theme=$2; shift 2 ;;
    --theme=*) theme=${1#*=}; shift ;;
    *) break ;;
    esac
done

case $theme in
system | dark | light) ;;
*)
    echo "yazi-themes: --theme must be system, dark or light" >&2
    exit 2
    ;;
esac

if [ -z "${YAZI_CONFIG_HOME:-}" ]; then
    overlay=$(themes yazi --theme "$theme") || overlay=
    if [ -n "$overlay" ]; then
        YAZI_CONFIG_HOME=$overlay
        export YAZI_CONFIG_HOME
    fi
fi

exec yazi "$@"
