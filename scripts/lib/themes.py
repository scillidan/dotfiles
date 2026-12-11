#!/usr/bin/env python3
"""Theme switching for the dotfiles scripts.

Called by the *-themes.sh wrappers, which are the user-facing entry points:

    python lib/themes.py appearance          # dark | light
    python lib/themes.py name yazi           # theme name for the current look
    python lib/themes.py yazi                # prepare and print YAZI_CONFIG_HOME
    python lib/themes.py eilmeldung          # prepare and print the -c dir
    python lib/themes.py alacritty           # prepare and print the import file
    python lib/themes.py zellij              # retheme live sessions
    python lib/themes.py apply [--observed X]
    python lib/themes.py cycle
    python lib/themes.py set system|dark|light

Config: ../data/themes.toml. Generated files: ../data/state/ (gitignored).

Standard library only; works with native Windows python from Git Bash.
"""

import os
import re
import shutil
import subprocess
import sys
import tomllib
from pathlib import Path

HERE = Path(__file__).resolve().parent
SCRIPTS = HERE.parent
DOTFILES = SCRIPTS.parent
CONFIG = SCRIPTS / "data" / "themes.toml"
STATE = SCRIPTS / "data" / "state"
APPEARANCE_FILE = STATE / "appearance"
MODE_FILE = STATE / "mode"

REPO = DOTFILES
ALACRITTY_THEMES = REPO / ".config" / "alacritty" / "themes"
ALACRITTY_CONFIG = REPO / ".config" / "alacritty" / "alacritty.toml"
MODES = ("system", "dark", "light")
CYCLE = {"system": "dark", "dark": "light", "light": "system"}


# --- config ------------------------------------------------------------------


def read_config():
    try:
        with CONFIG.open("r", encoding="utf-8-sig", newline="") as file:
            return tomllib.loads(file.read())
    except OSError:
        return {}
    except tomllib.TOMLDecodeError as exc:
        raise SystemExit(f"themes: {CONFIG} is not valid TOML: {exc}")


def mode():
    value = read_config().get("mode")
    return value if value in MODES else "system"


def theme_names(app):
    themes = read_config().get("themes", {})
    for table in (themes.get(app), themes):
        if isinstance(table, dict):
            dark, light = table.get("dark"), table.get("light")
            if isinstance(dark, str) or isinstance(light, str):
                return (
                    dark if isinstance(dark, str) else None,
                    light if isinstance(light, str) else None,
                )
    return None, None


def theme_name(app, appearance):
    dark, light = theme_names(app)
    name = light if appearance == "light" else dark
    if not name:
        raise SystemExit(f"themes: set [themes.{app}] dark/light in {CONFIG}")
    return name


def set_mode(value):
    if value not in MODES:
        raise SystemExit(f"themes: unknown mode {value!r}")
    text = CONFIG.read_text(encoding="utf-8-sig")
    newline = "\r\n" if "\r\n" in text else "\n"
    lines = text.splitlines()
    header = next(
        (i for i, line in enumerate(lines) if line.strip().startswith("[")),
        len(lines),
    )
    for index in range(header):
        if re.match(r"\s*mode\s*=", lines[index]):
            lines[index] = f'mode = "{value}"'
            break
    else:
        lines.insert(header, f'mode = "{value}"')
    CONFIG.write_text(newline.join(lines).rstrip() + newline, encoding="utf-8")


# --- appearance --------------------------------------------------------------


def os_appearance():
    if os.name == "nt":
        try:
            import winreg

            with winreg.OpenKey(
                winreg.HKEY_CURRENT_USER,
                r"Software\Microsoft\Windows\CurrentVersion\Themes\Personalize",
            ) as key:
                return (
                    "light"
                    if winreg.QueryValueEx(key, "AppsUseLightTheme")[0]
                    else "dark"
                )
        except OSError:
            return None
    try:
        result = subprocess.run(
            [
                "gdbus",
                "call",
                "--session",
                "--dest",
                "org.freedesktop.portal.Desktop",
                "--object-path",
                "/org/freedesktop/portal/desktop",
                "--method",
                "org.freedesktop.portal.Settings.ReadOne",
                "org.freedesktop.appearance",
                "color-scheme",
            ],
            capture_output=True,
            text=True,
            timeout=2,
            check=False,
        )
        match = re.search(r"uint32\s+([12])", result.stdout)
        if match:
            return "dark" if match.group(1) == "1" else "light"
    except (OSError, subprocess.TimeoutExpired):
        pass
    return None


def cached_appearance():
    try:
        value = APPEARANCE_FILE.read_text(encoding="utf-8").splitlines()[0].strip()
    except (OSError, IndexError):
        return None
    return value if value in ("dark", "light") else None


def appearance(observed=None):
    if observed in ("dark", "light"):
        return observed
    current_mode = mode()
    if current_mode != "system":
        return current_mode
    return os_appearance() or cached_appearance() or "dark"


def write_state(value):
    STATE.mkdir(parents=True, exist_ok=True)
    for path, text in (
        (APPEARANCE_FILE, f"{value}\n"),
        (MODE_FILE, f"{mode()}\n"),
    ):
        temporary = path.with_name(f".{path.name}.{os.getpid()}.tmp")
        temporary.write_text(text, encoding="utf-8", newline="")
        replace(temporary, path)


def replace(temporary, target):
    for attempt in range(100):
        try:
            os.replace(temporary, target)
            return
        except PermissionError:
            if os.name != "nt" or attempt == 99:
                temporary.unlink(missing_ok=True)
                raise
            import time

            time.sleep(0.01)


# --- app config locations ----------------------------------------------------


def yazi_config_dir():
    if os.name == "nt":
        base = Path(os.environ.get("APPDATA", Path.home() / "AppData" / "Roaming"))
        return base / "yazi" / "config"
    return Path(os.environ.get("XDG_CONFIG_HOME", Path.home() / ".config")) / "yazi"


def eilmeldung_config_dir():
    xdg = os.environ.get("XDG_CONFIG_HOME")
    if xdg:
        return Path(xdg) / "eilmeldung"
    home = Path.home() / ".config" / "eilmeldung"
    if (home / "config.toml").is_file():
        return home
    if os.name == "nt":
        base = Path(os.environ.get("APPDATA", Path.home() / "AppData" / "Roaming"))
        return base / "christo-auer" / "eilmeldung" / "config"
    return home


def link_dir(link, target):
    if os.path.lexists(link):
        try:
            if link.resolve() == target.resolve():
                return
        except OSError:
            pass
        if link.is_dir() and not link.is_symlink():
            os.rmdir(link)
        else:
            link.unlink()
    if os.name == "nt":
        subprocess.run(
            ["cmd", "/c", "mklink", "/J", str(link), str(target)],
            capture_output=True,
            check=True,
        )
    else:
        link.symlink_to(target, target_is_directory=True)


def set_keys(text, section, values):
    """Rewrite keys of [section] in place; keeps comments and line endings."""
    newline = "\r\n" if "\r\n" in text else "\n"
    lines = text.splitlines()
    header = None
    end = len(lines)
    for index, line in enumerate(lines):
        stripped = line.strip()
        if stripped.startswith("[") and stripped.endswith("]"):
            if header is not None:
                end = index
                break
            if stripped.lower() == f"[{section.lower()}]":
                header = index
    if header is None:
        joined = newline.join(lines).rstrip()
        block = "".join(f'{key} = "{value}"{newline}' for key, value in values.items())
        return f"{joined}{newline}{newline}[{section}]{newline}{block}"
    pending = dict(values)
    body = []
    last = 0
    for line in lines[header + 1 : end]:
        match = re.match(r"(\s*)([A-Za-z0-9_.-]+)\s*=", line)
        if match and match.group(2) in pending:
            key = match.group(2)
            body.append(f'{match.group(1)}{key} = "{pending.pop(key)}"')
            last = len(body)
        else:
            body.append(line)
    body[last:last] = [f'{key} = "{value}"' for key, value in pending.items()]
    merged = lines[: header + 1] + body + lines[end:]
    return newline.join(merged).rstrip() + newline


# --- per-app actions ---------------------------------------------------------


def prepare_yazi(value):
    source = yazi_config_dir()
    theme_file = source / "theme.toml"
    try:
        text = theme_file.read_text(encoding="utf-8-sig")
    except OSError as exc:
        raise SystemExit(f"yazi: cannot read {theme_file}: {exc}")
    name = theme_name("yazi", value)
    overlay = STATE / "yazi" / value
    overlay.mkdir(parents=True, exist_ok=True)
    for entry in ("plugins", "flavors"):
        if (source / entry).is_dir():
            link_dir(overlay / entry, source / entry)
    for entry in ("yazi.toml", "keymap.toml", "init.lua", "package.toml"):
        if (source / entry).is_file():
            shutil.copy2(source / entry, overlay / entry)
    rewritten = set_keys(text, "flavor", {"dark": name, "light": name})
    temporary = overlay / ".theme.toml.tmp"
    temporary.write_text(rewritten, encoding="utf-8", newline="")
    replace(temporary, overlay / "theme.toml")
    return overlay


def prepare_eilmeldung(value):
    source = eilmeldung_config_dir() / "config.toml"
    if not source.is_file():
        raise SystemExit(f"eilmeldung: cannot find {source}")
    name = theme_name("eilmeldung", value)
    real = Path(os.path.realpath(source)).parent
    overlay = STATE / "eilmeldung"
    overlay.mkdir(parents=True, exist_ok=True)
    text = source.read_text(encoding="utf-8-sig")
    temporary = overlay / ".config.toml.tmp"
    temporary.write_text(
        set_keys(text, "theme", {"base16_theme": name}), encoding="utf-8", newline=""
    )
    replace(temporary, overlay / "config.toml")
    if (real / "themes").is_dir():
        link_dir(overlay / "themes", real / "themes")
    return overlay


def prepare_alacritty(value):
    name = theme_name("alacritty", value)
    source = ALACRITTY_THEMES / name
    if not source.is_file():
        raise SystemExit(f"alacritty: cannot find theme {source}")
    STATE.mkdir(parents=True, exist_ok=True)
    target = STATE / "alacritty.toml"
    temporary = target.with_name(f".{target.name}.{os.getpid()}.tmp")
    shutil.copyfile(source, temporary)
    replace(temporary, target)
    return target


def retheme_zellij(value):
    try:
        sessions = subprocess.run(
            ["zellij", "list-sessions", "--short"],
            capture_output=True,
            text=True,
            timeout=2,
            check=False,
        )
        if sessions.returncode:
            return False
        for session in sessions.stdout.splitlines():
            subprocess.run(
                ["zellij", "--session", session, "action", f"set-{value}-theme"],
                capture_output=True,
                timeout=2,
                check=False,
            )
        return True
    except (OSError, subprocess.TimeoutExpired):
        return False


def apply(observed=None):
    value = appearance(observed)
    write_state(value)
    for prepare in (prepare_yazi, prepare_eilmeldung, prepare_alacritty):
        try:
            prepare(value)
        except (OSError, SystemExit):
            pass
    retheme_zellij(value)
    return value


# --- entry point -------------------------------------------------------------


def main(argv):
    action = argv[0] if argv else "appearance"
    if action == "appearance":
        print(appearance())
    elif action == "name":
        print(theme_name(argv[1], appearance()))
    elif action == "yazi":
        print(prepare_yazi(appearance()))
    elif action == "eilmeldung":
        print(prepare_eilmeldung(appearance()))
    elif action == "alacritty":
        print(prepare_alacritty(appearance()))
    elif action == "zellij":
        retheme_zellij(appearance())
    elif action == "apply":
        observed = None
        if "--observed" in argv:
            index = argv.index("--observed")
            if index + 1 < len(argv):
                observed = argv[index + 1]
        apply(observed)
    elif action == "cycle":
        set_mode(CYCLE[mode()])
        apply()
    elif action == "set" and len(argv) > 1:
        set_mode(argv[1])
        apply()
    else:
        raise SystemExit(
            "usage: appearance | name <app> | yazi | eilmeldung | alacritty | "
            "zellij | apply [--observed dark|light] | cycle | set <mode>"
        )


if __name__ == "__main__":
    main(sys.argv[1:])
