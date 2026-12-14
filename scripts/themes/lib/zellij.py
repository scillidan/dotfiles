"""Zellij: retheme live sessions (no generated file)."""

import shutil
import subprocess

NAME = "zellij"
KIND = "action"
MECHANISM = "live sessions: action set-<appearance>-theme (new ones: themes.kdl)"


def detect():
    return shutil.which("zellij") is not None


def config_lines(value):
    return [
        "new:     themes.kdl theme_dark/theme_light",
        f"live:    zellij --session <name> action set-{value}-theme",
    ]


def prepare(value):
    try:
        sessions = subprocess.run(
            ["zellij", "list-sessions", "--short"],
            capture_output=True,
            text=True,
            timeout=2,
            check=False,
        )
        if sessions.returncode:
            return None
        for session in sessions.stdout.splitlines():
            subprocess.run(
                ["zellij", "--session", session, "action", f"set-{value}-theme"],
                capture_output=True,
                timeout=2,
                check=False,
            )
    except (OSError, subprocess.TimeoutExpired):
        pass
    return None
