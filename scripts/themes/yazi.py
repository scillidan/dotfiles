"""Yazi: one generated config dir per appearance (YAZI_CONFIG_HOME)."""

import os
import shutil

import config
from fs import link_dir, write_atomic
from paths import STATE
from toml import set_keys

NAME = "yazi"
KIND = "launcher"
MECHANISM = "YAZI_CONFIG_HOME -> state/yazi/<appearance>"
COPIED = ("yazi.toml", "keymap.toml", "init.lua", "package.toml")


def config_dir():
    if os.name == "nt":
        base = os.environ.get("APPDATA", str(os.path.expanduser("~/AppData/Roaming")))
        return os.path.join(base, "yazi", "config")
    base = os.environ.get("XDG_CONFIG_HOME") or os.path.expanduser("~/.config")
    return os.path.join(base, "yazi")


def detect():
    return os.path.isfile(os.path.join(config_dir(), "theme.toml"))


def config_lines(value):
    overlay = os.path.join(STATE, "yazi", value)
    return [
        f"config:  {os.path.join(config_dir(), 'theme.toml')}",
        f"overlay: {overlay}",
        f"env:     YAZI_CONFIG_HOME={overlay}",
    ]


def prepare(value):
    source = config_dir()
    theme_file = os.path.join(source, "theme.toml")
    try:
        with open(theme_file, encoding="utf-8-sig") as file:
            text = file.read()
    except OSError as exc:
        raise SystemExit(f"yazi: cannot read {theme_file}: {exc}")
    overlay = os.path.join(STATE, "yazi", value)
    os.makedirs(overlay, exist_ok=True)
    for entry in ("plugins", "flavors"):
        if os.path.isdir(os.path.join(source, entry)):
            link_dir(os.path.join(overlay, entry), os.path.join(source, entry))
    for entry in COPIED:
        if os.path.isfile(os.path.join(source, entry)):
            shutil.copy2(os.path.join(source, entry), os.path.join(overlay, entry))
    title = config.name(NAME, value)
    write_atomic(
        os.path.join(overlay, "theme.toml"),
        set_keys(text, "flavor", {"dark": title, "light": title}),
    )
    return overlay
