#!/usr/bin/env bash
set -euo pipefail

# Alacritty with this run's theme; alacritty-themes.sh is on PATH.
exec alacritty-themes.sh \
	--working-directory "$USERHOME/Downloads" \
	"$@" \
	--command "${SHELL:-/bin/bash}" -l
