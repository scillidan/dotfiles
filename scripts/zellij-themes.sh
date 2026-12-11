#!/bin/sh
# Theme wrapper: retheme running Zellij sessions for the current appearance.
set -eu

self=$0
case $self in */*) ;; *) self=$(command -v "$self") ;; esac
dir=$(CDPATH= cd -- "$(dirname -- "$self")" && pwd -P)
. "$dir/lib/theme-shell.sh"

themes zellij
