#!/bin/sh
# Theme wrapper: launch eilmeldung with a config dir carrying the current theme.
set -eu

for arg in "$@"; do
    case $arg in
    -c | --config-dir | --config-dir=*) exec eilmeldung "$@" ;;
    esac
done

self=$0
case $self in */*) ;; *) self=$(command -v "$self") ;; esac
dir=$(CDPATH= cd -- "$(dirname -- "$self")" && pwd -P)
. "$dir/lib/theme-shell.sh"

overlay=$(themes eilmeldung) || overlay=
if [ -n "$overlay" ]; then
    exec eilmeldung -c "$overlay" "$@"
fi
exec eilmeldung "$@"
