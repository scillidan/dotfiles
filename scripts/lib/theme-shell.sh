# Sourced by ../*-themes.sh after they resolve their own directory.
# Defines themes(), which runs lib/themes.py with a usable Python.

themes_python=${THEMES_PYTHON:-}
if [ -z "$themes_python" ]; then
    if command -v python3 >/dev/null 2>&1; then
        themes_python=python3
    elif command -v python >/dev/null 2>&1; then
        themes_python=python
    else
        printf '%s: no python found (set THEMES_PYTHON)\n' "${0##*/}" >&2
        exit 1
    fi
fi

themes() {
    "$themes_python" "$dir/lib/themes.py" "$@"
}
