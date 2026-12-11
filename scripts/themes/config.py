"""Themes, mode and colour names from themes.toml."""

import tomllib

from paths import CONFIG

MODES = ("system", "dark", "light")


def load():
    try:
        with CONFIG.open("r", encoding="utf-8-sig", newline="") as file:
            return tomllib.loads(file.read())
    except OSError:
        return {}
    except tomllib.TOMLDecodeError as exc:
        raise SystemExit(f"themes: {CONFIG} is not valid TOML: {exc}")


def mode():
    value = load().get("mode")
    return value if value in MODES else "system"


def names(app):
    """(dark, light): [themes.<app>] wins, [themes] fills the gaps."""
    themes = load().get("themes", {})
    for table in (themes.get(app), themes):
        if isinstance(table, dict):
            dark, light = table.get("dark"), table.get("light")
            if isinstance(dark, str) or isinstance(light, str):
                return (
                    dark if isinstance(dark, str) else None,
                    light if isinstance(light, str) else None,
                )
    return None, None


def name(app, appearance):
    dark, light = names(app)
    chosen = light if appearance == "light" else dark
    if not chosen:
        raise SystemExit(f"themes: set [themes.{app}] dark/light in {CONFIG}")
    return chosen
