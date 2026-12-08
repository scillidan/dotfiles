#!/usr/bin/env bash
set -euo pipefail

repo="${ZJSTATUS_REPO:-dj95/zjstatus}"
plugin="$(dirname "${BASH_SOURCE[0]}")/../plugins/zjstatus.wasm"

if [ "${1:-}" = "--check" ]; then
  echo "${plugin}: $(wc -c <"${plugin}" | tr -d ' ') bytes"
  exit 0
fi

latest="$(curl -fsSL --retry 3 "https://api.github.com/repos/${repo}/releases/latest" |
  grep -o '"tag_name": *"[^"]*"' | head -1 | cut -d'"' -f4)"
echo "${latest}"

if grep -qx "version = ${latest}" "${plugin}.version" 2>/dev/null; then
  exit 0
fi

mkdir -p "$(dirname "${plugin}")"
curl -fL --retry 3 -o "${plugin}.tmp" \
  "${ZJSTATUS_PROXY:-}https://github.com/${repo}/releases/download/${latest}/zjstatus.wasm"
mv "${plugin}.tmp" "${plugin}"
echo "version = ${latest}" >"${plugin}.version"
