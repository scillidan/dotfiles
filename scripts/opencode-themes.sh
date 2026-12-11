#!/bin/sh
# Theme wrapper: point OpenCode at the appearance for this run, then launch.
#   --theme system|dark|light   (default: system)
#   --config                    print the theme names and env value, then exit
set -eu

self=$0
case $self in */*) ;; *) self=$(command -v "$self") ;; esac
dir=$(CDPATH= cd -- "$(dirname -- "$self")" && pwd -P)
. "$dir/lib/theme-shell.sh"

theme=system
while [ "$#" -gt 0 ]; do
    case $1 in
    --config) exec "$themes_python" "$dir/lib/themes.py" config opencode ;;
    --theme) [ "$#" -ge 2 ] || { echo "opencode-themes: --theme needs a value" >&2; exit 2; }; theme=$2; shift 2 ;;
    --theme=*) theme=${1#*=}; shift ;;
    *) break ;;
    esac
done

case $theme in
system | dark | light) ;;
*)
    echo "opencode-themes: --theme must be system, dark or light" >&2
    exit 2
    ;;
esac

if [ -z "${OPENCODE_CLI_CONFIG_CONTENT:-}" ]; then
    look=$(themes opencode --theme "$theme")
    OPENCODE_CLI_CONFIG_CONTENT="{\"theme\":{\"mode\":\"$look\"}}"
    export OPENCODE_CLI_CONFIG_CONTENT
fi

exec opencode "$@"
