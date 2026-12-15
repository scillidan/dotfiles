"""Themes, mode and colour names from themes.toml."""

import re

try:
    import tomllib
except ImportError:
    tomllib = None

from paths import CONFIG

MODES = ("system", "dark", "light")


def _parse_simple(text):
    """Parse the flat themes.toml schema for Python builds without tomllib."""
    data = {}
    current = data
    for raw in text.splitlines():
        line = raw.strip()
        header = re.match(r"^\[([^\]]+)\]$", line)
        if header:
            current = data
            for part in header.group(1).split("."):
                current = current.setdefault(part.strip(), {})
            continue
        entry = re.match(r'^([A-Za-z0-9_.-]+)\s*=\s*"([^"]*)"', line)
        if entry:
            current[entry.group(1)] = entry.group(2)
    return data


def load():
    try:
        with CONFIG.open("r", encoding="utf-8-sig", newline="") as file:
            text = file.read()
    except OSError:
        return {}
    if tomllib is None:
        return _parse_simple(text)
    try:
        return tomllib.loads(text)
    except tomllib.TOMLDecodeError as exc:
        raise SystemExit(f"themes: {CONFIG} is not valid TOML: {exc}")


def mode():
    value = load().get("mode")
    return value if value in MODES else "system"


def names(app):
    """(dark, light): [themes.<app>] wins, [themes] fills the gaps."""
    themes = load().get("themes", {})
    dark, light = None, None
    for table in (themes.get(app), themes):
        if isinstance(table, dict):
            if dark is None and isinstance(table.get("dark"), str):
                dark = table["dark"]
            if light is None and isinstance(table.get("light"), str):
                light = table["light"]
    return dark, light


def name(app, appearance):
    dark, light = names(app)
    chosen = light if appearance == "light" else dark
    if not chosen:
        raise SystemExit(f"themes: set [themes.{app}] dark/light in {CONFIG}")
    return chosen
