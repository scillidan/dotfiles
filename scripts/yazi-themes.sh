#!/bin/sh
# Theme wrapper: give Yazi the flavour for the current appearance, then launch.
# Works on Linux and on Windows from Git for Windows' Git Bash.
set -eu

self=$0
case $self in */*) ;; *) self=$(command -v "$self") ;; esac
dir=$(CDPATH= cd -- "$(dirname -- "$self")" && pwd -P)
. "$dir/lib/theme-shell.sh"

if [ -z "${YAZI_CONFIG_HOME:-}" ]; then
    overlay=$(themes yazi) || overlay=
    if [ -n "$overlay" ]; then
        YAZI_CONFIG_HOME=$overlay
        export YAZI_CONFIG_HOME
    fi
fi

exec yazi "$@"
