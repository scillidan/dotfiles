#!/bin/sh
# Theme wrapper: point OpenCode at the current appearance, then launch.
set -eu

self=$0
case $self in */*) ;; *) self=$(command -v "$self") ;; esac
dir=$(CDPATH= cd -- "$(dirname -- "$self")" && pwd -P)
. "$dir/lib/theme-shell.sh"

if [ -z "${OPENCODE_CLI_CONFIG_CONTENT:-}" ]; then
    look=$(themes appearance)
    OPENCODE_CLI_CONFIG_CONTENT="{\"theme\":{\"mode\":\"$look\"}}"
    export OPENCODE_CLI_CONFIG_CONTENT
fi

exec opencode "$@"
