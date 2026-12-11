#!/usr/bin/env python3
"""Theme switching for the dotfiles scripts.

Human interface (see ../.justfile):

    just                # list apps that switch automatically
    just config yazi    # paths, env values and colour names for an app

Launcher interface (see ../*-themes.sh, all take --theme system|dark|light):

    themes.py yazi   [--theme X]   # print YAZI_CONFIG_HOME
    themes.py eilmeldung [--theme X]   # print the -c dir
    themes.py alacritty [--theme X]    # print the import file
    themes.py opencode  [--theme X]    # print the appearance
    themes.py zellij    [--theme X]    # retheme live sessions

Internal (WezTerm and Neovim triggers only):

    themes.py apply [--observed dark|light]
    themes.py cycle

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

ALACRITTY_THEMES = DOTFILES / ".config" / "alacritty" / "themes"
ALACRITTY_CONFIG = DOTFILES / ".config" / "alacritty" / "alacritty.toml"
WEZTERM_CONFIG = DOTFILES / ".config" / "wezterm" / "wezterm.lua"
NVIM_CONFIG = DOTFILES / ".config" / "nvim" / "lua" / "config" / "theme.lua"

MODES = ("system", "dark", "light")
CYCLE = {"system": "dark", "dark": "light", "light": "system"}
APPS = ("yazi", "eilmeldung", "alacritty", "opencode", "zellij", "wezterm", "nvim")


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
    """(dark, light) for an app: [themes.<app>] overrides [themes]."""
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


def theme_name(app, value):
    dark, light = theme_names(app)
    name = light if value == "light" else dark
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
        (index for index, line in enumerate(lines) if line.strip().startswith("[")),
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


def appearance(theme="system", observed=None):
    if theme in ("dark", "light"):
        return theme
    if observed in ("dark", "light"):
        return observed
    current = mode()
    if current != "system":
        return current
    return os_appearance() or cached_appearance() or "dark"


def write_state(value):
    STATE.mkdir(parents=True, exist_ok=True)
    for path, text in ((APPEARANCE_FILE, f"{value}\n"), (MODE_FILE, f"{mode()}\n")):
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


# --- per-app preparation -----------------------------------------------------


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
    value = appearance(observed=observed)
    write_state(value)
    for prepare in (prepare_yazi, prepare_eilmeldung, prepare_alacritty):
        try:
            prepare(value)
        except (OSError, SystemExit):
            pass
    retheme_zellij(value)
    return value


# --- detection and reporting -------------------------------------------------


def detected(app):
    if app == "yazi":
        return (yazi_config_dir() / "theme.toml").is_file()
    if app == "eilmeldung":
        return (eilmeldung_config_dir() / "config.toml").is_file()
    if app == "alacritty":
        return ALACRITTY_THEMES.is_dir() and ALACRITTY_CONFIG.is_file()
    if app == "opencode":
        return shutil.which("opencode") is not None
    if app == "zellij":
        return shutil.which("zellij") is not None
    if app == "wezterm":
        return WEZTERM_CONFIG.is_file()
    if app == "nvim":
        return NVIM_CONFIG.is_file()
    return False


def mechanism(app):
    return {
        "yazi": "YAZI_CONFIG_HOME -> state/yazi/<appearance>",
        "eilmeldung": "-c state/eilmeldung",
        "alacritty": "--option general.import=['state/alacritty.toml']",
        "opencode": "OPENCODE_CLI_CONFIG_CONTENT",
        "zellij": "zellij --session ... action set-<appearance>-theme",
        "wezterm": "reads state/appearance + state/mode",
        "nvim": "reads state/appearance (1s timer)",
    }[app]


def names_line(app, value):
    dark, light = theme_names(app)
    shown = []
    for label, name in (("dark", dark), ("light", light)):
        if app == "wezterm" and name == "":
            shown.append(f"{label}=<built-in>")
        elif name:
            shown.append(f"{label}={name}")
    return f"{', '.join(shown) or '<unset>'}" + f"  (now: {value})"


def config_lines(app, value):
    if app == "yazi":
        return [
            f"config:  {yazi_config_dir() / 'theme.toml'}",
            f"overlay: {STATE / 'yazi' / value}",
            f"env:     YAZI_CONFIG_HOME={STATE / 'yazi' / value}",
        ]
    if app == "eilmeldung":
        return [
            f"config:  {eilmeldung_config_dir() / 'config.toml'}",
            f"overlay: {STATE / 'eilmeldung'}",
            f"args:    -c {STATE / 'eilmeldung'}",
        ]
    if app == "alacritty":
        return [
            f"themes:  {ALACRITTY_THEMES}",
            f"config:  {ALACRITTY_CONFIG}",
            f"import:  {STATE / 'alacritty.toml'}",
            f"args:    --config-file {ALACRITTY_CONFIG} "
            f"--option general.import=['{STATE / 'alacritty.toml'}']",
        ]
    if app == "opencode":
        return [
            'env:     OPENCODE_CLI_CONFIG_CONTENT={"theme":{"mode":"' + value + '"}}'
        ]
    if app == "zellij":
        return ["args:    zellij --session <name> action set-" + value + "-theme"]
    if app == "wezterm":
        return [
            f"state:   {APPEARANCE_FILE} (appearance), {MODE_FILE} (mode)",
            f"config:  {WEZTERM_CONFIG}",
            "key:     LEADER|SHIFT C = cycle",
        ]
    if app == "nvim":
        return [
            f"state:   {APPEARANCE_FILE} (1s timer)",
            f"config:  {NVIM_CONFIG}",
            "key:     config.theme.cycle()",
        ]
    return []


# --- entry point -------------------------------------------------------------


def take_theme(argv):
    """Remove --theme/--theme=X from argv; return (theme, remaining)."""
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


def main(argv):
    action = argv[0] if argv else "list"
    theme, rest = take_theme(argv[1:])

    if action == "list":
        for name in APPS:
            state = "enabled" if detected(name) else "missing"
            print(f"{name:<11} {state:<8} {mechanism(name)}")
        return

    if action == "config":
        value = appearance(theme)
        targets = [name for name in rest if name in APPS] or list(APPS)
        for name in targets:
            print(name)
            print(f"  names:   {names_line(name, value)}")
            for line in config_lines(name, value):
                print(f"  {line}")
            status = "enabled" if detected(name) else "missing (not installed)"
            print(f"  status:  {status}")
            print()
        return

    value = appearance(theme)
    if action == "appearance":
        print(value)
    elif action == "yazi":
        print(prepare_yazi(value))
    elif action == "eilmeldung":
        print(prepare_eilmeldung(value))
    elif action == "alacritty":
        print(prepare_alacritty(value))
    elif action == "opencode":
        print(value)
    elif action == "zellij":
        retheme_zellij(value)
    elif action == "apply":
        observed = None
        if "--observed" in rest:
            index = rest.index("--observed")
            if index + 1 < len(rest):
                observed = rest[index + 1]
        apply(observed)
    elif action == "cycle":
        set_mode(CYCLE[mode()])
        apply()
    else:
        raise SystemExit(
            "usage: list | config [app...] | appearance | yazi | eilmeldung | "
            "alacritty | opencode | zellij | apply | cycle"
        )


if __name__ == "__main__":
    main(sys.argv[1:])
