"""Entry point behind the *-themes.sh wrappers.

theme.py list
theme.py config [app ...]
theme.py yazi|eilmeldung|alacritty|opencode|zellij [--theme X]
"""

import sys

import alacritty
import config
import eilmeldung
import nvim
import opencode
import probe
import qutebrowser
import wezterm
import yazi
import zellij

APPS = (yazi, eilmeldung, alacritty, opencode, zellij, wezterm, nvim, qutebrowser)
MODULES = {app.NAME: app for app in APPS}
MODES = ("system", "dark", "light")


def take_theme(argv):
    theme = "system"
    rest = []
    index = 0
    while index < len(argv):
        arg = argv[index]
        if arg == "--theme" and index + 1 < len(argv):
            theme = argv[index + 1]
            index += 2
            continue
        if arg.startswith("--theme="):
            theme = arg.split("=", 1)[1]
            index += 1
            continue
        rest.append(arg)
        index += 1
    if theme not in MODES:
        raise SystemExit(
            f"themes: --theme must be system, dark or light (got {theme!r})"
        )
    return theme, rest


def names_line(app):
    dark, light = config.names(app.NAME)
    shown = []
    for label, name in (("dark", dark), ("light", light)):
        if app.NAME == "wezterm" and name == "":
            shown.append(f"{label}=<built-in>")
        elif name:
            shown.append(f"{label}={name}")
    return ", ".join(shown) or "<unset>"


def show_list():
    for app in APPS:
        status = "enabled" if app.detect() else "missing"
        print(f"{app.NAME:<11} {app.KIND:<9} {status:<8} {app.MECHANISM}")


def show_config(apps, value):
    if apps:
        unknown = [name for name in apps if name not in MODULES]
        if unknown:
            raise SystemExit(
                f"themes: unknown app {', '.join(unknown)} "
                f"(known: {', '.join(MODULES)})"
            )
        targets = [MODULES[name] for name in apps]
    else:
        targets = list(APPS)
    for app in targets:
        print(app.NAME)
        print(f"  mode:    {config.mode()} (now: {value})")
        print(f"  names:   {names_line(app)}")
        for line in app.config_lines(value):
            print(f"  {line}")
        status = "enabled" if app.detect() else "missing (not installed)"
        print(f"  status:  {status}")
        print()


def main(argv):
    action = argv[0] if argv else "list"
    theme, rest = take_theme(argv[1:])
    if action == "list":
        show_list()
        return
    if action == "config":
        show_config(rest, probe.appearance(theme))
        return
    app = MODULES.get(action)
    if app is None or not hasattr(app, "prepare"):
        actions = " | ".join(app.NAME for app in APPS if hasattr(app, "prepare"))
        raise SystemExit(f"usage: list | config [app...] | {actions}")
    result = app.prepare(probe.appearance(theme))
    if result:
        print(result)


if __name__ == "__main__":
    main(sys.argv[1:])
