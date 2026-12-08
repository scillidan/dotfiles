#!/bin/sh
# Launcher for ./lib/zellij_session.py
#
# Supported environments:
#   - Linux
#   - Windows, from Git for Windows' Git Bash (MINGW / MSYS)
#
# Layout (keep the two files together):
#   ./zellij_session.sh
#   ./lib/zellij_session.py
#
# Install: put this directory on PATH, chmod +x zellij_session.sh, then call
#          `zellij_session.sh [name|dir]` instead of `python3 ...py`.
#
# Environment:
#   ZELLIJ_SESSION_PY           path to lib/zellij_session.py
#                               (default: ./lib/zellij_session.py next to this file)
#   ZELLIJ_SESSION_PYTHON       Python to launch (default: python3, then python)
#                               On Git Bash it MUST be a Windows python.exe.
#   ZELLIJ_BIN                  zellij executable (default: zellij). On Git Bash
#                               an MSYS path is converted with cygpath for you.
#   ZELLIJ_SESSION_NO_TTY_CHECK=1   skip the interactive-terminal check

set -eu

prog=${0##*/}

usage() {
    cat <<EOF
Usage: $prog [SESSION|DIR|-h|--help]

  (none)   attach or create the "session" session
  SESSION  attach or create a named session
  DIR      change into DIR and name the session after the directory

Runs on Linux and on Windows from Git for Windows' Git Bash.
Overrides: ZELLIJ_SESSION_PY, ZELLIJ_SESSION_PYTHON, ZELLIJ_BIN
EOF
}

# --- arguments ---------------------------------------------------------------
case ${1-} in
    -h|--help) usage; exit 0 ;;
esac
if [ "$#" -gt 1 ]; then
    printf '%s: expected at most one argument\n' "$prog" >&2
    exit 2
fi

# --- locate ./lib/zellij_session.py ------------------------------------------
self=$0
case $self in
    */*) ;;
    *)  # invoked via PATH, e.g. `zellij_session.sh`
        if resolved=$(command -v "$self" 2>/dev/null); then
            self=$resolved
        fi
        ;;
esac
if command -v readlink >/dev/null 2>&1; then
    if resolved=$(readlink -f "$self" 2>/dev/null) && [ -n "$resolved" ]; then
        self=$resolved
    fi
fi
dir=$(CDPATH= cd "$(dirname "$self")" && pwd -P)
script=${ZELLIJ_SESSION_PY:-$dir/lib/zellij_session.py}
if [ ! -f "$script" ]; then
    printf '%s: cannot find %s (set ZELLIJ_SESSION_PY)\n' "$prog" "$script" >&2
    exit 1
fi

# --- host Python -------------------------------------------------------------
if [ -n "${ZELLIJ_SESSION_PYTHON:-}" ]; then
    python=$ZELLIJ_SESSION_PYTHON
elif command -v python3 >/dev/null 2>&1; then
    python=$(command -v python3)
elif command -v python >/dev/null 2>&1; then
    python=$(command -v python)
else
    printf '%s: no python found (set ZELLIJ_SESSION_PYTHON)\n' "$prog" >&2
    exit 1
fi

# --- platform ----------------------------------------------------------------
case $(uname -s 2>/dev/null || printf unknown) in
    MINGW*|MSYS*) git_bash=1 ;;
    *)            git_bash=0 ;;
esac

# Linux: nothing to translate, keep the process replacement.
if [ "$git_bash" -eq 0 ]; then
    if [ "$#" -eq 0 ]; then
        exec "$python" "$script"
    fi
    exec "$python" "$script" "$@"
fi

# --- Git for Windows' Git Bash -----------------------------------------------
if [ -z "${ZELLIJ_SESSION_NO_TTY_CHECK:-}" ] && [ ! -t 0 ]; then
    printf '%s: stdin is not a terminal; run this from an interactive Git Bash\n' "$prog" >&2
    exit 1
fi

# A MSYS python would report os.name == "posix" and take the Linux branch of
# the Python script, which is wrong for a native zellij.exe. Fail loudly.
py_name=$("$python" -c 'import os; print(os.name)' 2>/dev/null || printf unknown)
if [ "$py_name" != nt ]; then
    printf '%s: %s reports os.name=%s, not nt.\n' "$prog" "$python" "$py_name" >&2
    printf '%s: set ZELLIJ_SESSION_PYTHON to a Windows python.exe.\n' "$prog" >&2
    exit 1
fi

if ! command -v cygpath >/dev/null 2>&1; then
    printf '%s: cygpath not found; this launcher needs Git Bash utilities\n' "$prog" >&2
    exit 1
fi

# zellij.exe must be resolvable by the Win32 child.
if [ -z "${ZELLIJ_BIN:-}" ] && ! command -v zellij >/dev/null 2>&1; then
    printf '%s: zellij.exe not found on PATH.\n' "$prog" >&2
    printf '%s: install Zellij for Windows (>= 0.44) or set ZELLIJ_BIN to its full path.\n' "$prog" >&2
    exit 1
fi

# Hand Win32 paths to Windows programs. Do it here, then stop MSYS from
# rewriting the argv of python.exe / zellij.exe a second time.
if [ -n "${ZELLIJ_BIN:-}" ]; then
    case $ZELLIJ_BIN in
        */*) ZELLIJ_BIN=$(cygpath -w "$ZELLIJ_BIN"); export ZELLIJ_BIN ;;
    esac
fi
win_script=$(cygpath -w "$script")

has_arg=0
win_arg=
if [ "$#" -gt 0 ]; then
    has_arg=1
    arg=$1
    if [ -d "$arg" ]; then
        arg=$(cygpath -w "$arg")
    fi
    win_arg=$arg
fi

export MSYS2_ARG_CONV_EXCL='*'
if [ "$has_arg" -eq 0 ]; then
    exec "$python" "$win_script"
fi
exec "$python" "$win_script" "$win_arg"
