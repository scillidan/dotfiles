"""Small file helpers: atomic writes and directory links."""

import os
import subprocess
import time


def replace(temporary, target):
    for attempt in range(100):
        try:
            os.replace(temporary, target)
            return
        except PermissionError:
            if os.name != "nt" or attempt == 99:
                try:
                    os.unlink(temporary)
                except OSError:
                    pass
                raise
            time.sleep(0.01)


def write_atomic(target, text):
    directory = os.path.dirname(target) or "."
    temporary = os.path.join(
        directory, f".{os.path.basename(target)}.{os.getpid()}.tmp"
    )
    with open(temporary, "w", encoding="utf-8", newline="") as file:
        file.write(text)
    replace(temporary, target)


def link_dir(link, target):
    if os.path.lexists(link):
        try:
            if os.path.realpath(link) == os.path.realpath(target):
                return
        except OSError:
            pass
        if os.path.isdir(link) and not os.path.islink(link):
            os.rmdir(link)
        else:
            os.unlink(link)
    if os.name == "nt":
        subprocess.run(
            ["cmd", "/c", "mklink", "/J", link, target],
            capture_output=True,
            check=True,
        )
    else:
        os.symlink(target, link, target_is_directory=True)
