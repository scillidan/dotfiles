#!/usr/bin/env bash
# Open Alacritty with this run's theme, running the given command.
# With no arguments it just opens the usual themed shell.

set -euo pipefail

if [ "$#" -eq 0 ]; then
	exec alacritty.sh
fi

exec alacritty-themes.sh --hold --command bash -lc "$*"
