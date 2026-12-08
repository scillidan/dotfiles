#!/usr/bin/env python3
"""Attach to a Zellij session, creating it when it does not exist.

Called by ../zellij_session.sh. The launcher is what guarantees an interactive
console and converts MSYS paths, so on Windows run it through the launcher.

Usage (via the launcher):
    zellij_session.sh                 # session "session"
    zellij_session.sh <name>          # named session
    zellij_session.sh <dir>           # session named after the directory

`zellij attach --create` is Zellij's atomic attach-or-create operation, so no
`list-sessions` round trip (and no check/act race) is needed. Every session
uses the default layout; only "session" is special, and only in that it has no
directory to name it after.

Supported: Linux, and Windows through Git for Windows' Git Bash with a native
Windows python.exe + native zellij.exe (>= 0.44).

Environment:
    ZELLIJ_BIN   zellij executable (default: zellij); may be a full path
"""

import os
import re
import subprocess
import sys

USAGE = """usage: zellij_session.sh [SESSION|DIR|-h|--help]

  (none)   attach or create the "session" session
  SESSION  attach or create a named session
  DIR      change into DIR and name the session after the directory
"""

ZELLIJ_BIN = os.environ.get("ZELLIJ_BIN") or "zellij"


def main():
    argv = sys.argv[1:]
    if argv and argv[0] in ("-h", "--help"):
        sys.stdout.write(USAGE)
        return
    if argv and argv[0] == "--":
        argv = argv[1:]
    if len(argv) > 1:
        sys.exit("zellij_session: expected at most one argument")

    target = argv[0] if argv else "session"
    if target == "":
        sys.exit("zellij_session: empty session name")

    path = os.path.expanduser(target)
    if os.path.isdir(path):
        os.chdir(path)
        name = os.path.basename(os.path.abspath(path))
    else:
        name = target

    # Keep Unicode letters (Chinese directory names, etc.); fold only the
    # characters Zellij would not want in a session name into a single dash.
    name = re.sub(r"[^\w-]+", "-", name, flags=re.UNICODE).strip("-") or "session"

    args = [ZELLIJ_BIN, "attach", "--create", name]

    if os.name == "nt":
        # Native Windows Zellij needs a live client when creating a session.
        # The launcher already checked stdin with `-t 0`; a Win32 python under
        # mintty can mis-report os.isatty(), so do not check again here.
        #
        # Known caveat: native Windows Zellij does not inherit the launching
        # shell's cwd, so new panes may open in %USERPROFILE% even after the
        # os.chdir() above. If that bites, append
        #   ["options", "--default-cwd", os.getcwd()]
        # after `name` (check `zellij attach --help` on your version first).
        rc = subprocess.call(args)
        sys.exit(rc if rc >= 0 else 128 + (-rc))

    os.execvp(ZELLIJ_BIN, args)


if __name__ == "__main__":
    main()
