#!/bin/sh
# Theme wrapper: launch Alacritty importing this run's theme.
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
    --config) exec "$themes_python" "$dir/lib/themes.py" config alacritty ;;
    --theme) [ "$#" -ge 2 ] || { echo "alacritty-themes: --theme needs a value" >&2; exit 2; }; theme=$2; shift 2 ;;
    --theme=*) theme=${1#*=}; shift ;;
    *) break ;;
    esac
done

case $theme in
system | dark | light) ;;
*)
    echo "alacritty-themes: --theme must be system, dark or light" >&2
    exit 2
    ;;
esac

theme_file=$(themes alacritty --theme "$theme")
config=${ALACRITTY_CONFIG:-$dir/../.config/alacritty/alacritty.toml}

exec alacritty \
    --config-file "$config" \
    --option="general.import=['$theme_file']" \
    "$@"
