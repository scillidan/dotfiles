#!/usr/bin/env bash
set -euo pipefail

# Theme switching lives in alacritty-themes.sh next to this file.
here=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)
exec "$here/themes/alacritty-themes.sh" \
	--working-directory "$USERHOME/Downloads" \
	"$@" \
	--command "${SHELL:-/bin/bash}" -l
