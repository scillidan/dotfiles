#!/bin/sh
# Theme wrapper: retheme running Zellij sessions for this run.
# New sessions already follow themes.kdl (theme_dark/theme_light) and the
# terminal's reported scheme; only live sessions need this.
#   --theme system|dark|light   (default: system)
#   --config                    print the theme names and command, then exit
set -eu

self=$0
case $self in */*) ;; *) self=$(command -v "$self") ;; esac
dir=$(CDPATH= cd -- "$(dirname -- "$self")" && pwd -P)
. "$dir/theme-shell.sh"

theme=system
while [ "$#" -gt 0 ]; do
    case $1 in
    --config) exec "$themes_python" "$dir/theme.py" config zellij ;;
    --theme) [ "$#" -ge 2 ] || { echo "zellij-themes: --theme needs a value" >&2; exit 2; }; theme=$2; shift 2 ;;
    --theme=*) theme=${1#*=}; shift ;;
    *) break ;;
    esac
done

case $theme in
system | dark | light) ;;
*)
    echo "zellij-themes: --theme must be system, dark or light" >&2
    exit 2
    ;;
esac

themes zellij --theme "$theme"
