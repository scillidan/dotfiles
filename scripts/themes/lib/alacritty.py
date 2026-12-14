"""Alacritty: launch with a generated config importing the user file + theme."""

import os
import shutil

import config
from fs import replace, write_atomic
from paths import DOTFILES, STATE

NAME = "alacritty"
KIND = "launcher"
MECHANISM = "--config-file state/alacritty.toml (imports user config + theme)"
THEMES = os.path.join(DOTFILES, ".config", "alacritty", "themes")
USER_CONFIG = os.path.join(DOTFILES, ".config", "alacritty", "alacritty.toml")
THEME = os.path.join(STATE, "alacritty-theme.toml")
LAUNCH = os.path.join(STATE, "alacritty.toml")


def detect():
    return os.path.isdir(THEMES) and os.path.isfile(USER_CONFIG)


def config_lines(value):
    return [
        f"themes:  {THEMES}",
        f"config:  {USER_CONFIG}",
        f"theme:   {THEME}",
        f"launch:  {LAUNCH}",
        f"args:    --config-file {LAUNCH}",
    ]


def prepare(value):
    source = os.path.join(THEMES, config.name(NAME, value))
    if not os.path.isfile(source):
        raise SystemExit(f"alacritty: cannot find theme {source}")
    if not os.path.isfile(USER_CONFIG):
        raise SystemExit(f"alacritty: cannot find {USER_CONFIG}")
    os.makedirs(STATE, exist_ok=True)
    temporary = os.path.join(STATE, f".alacritty-theme.toml.{os.getpid()}.tmp")
    shutil.copyfile(source, temporary)
    replace(temporary, THEME)
    user_config = os.path.relpath(USER_CONFIG, STATE).replace(os.sep, "/")
    theme = os.path.relpath(THEME, STATE).replace(os.sep, "/")
    write_atomic(
        LAUNCH,
        "# Generated: theme.py alacritty --theme system|dark|light\n"
        "[general]\n"
        "import = [\n"
        f"  '{user_config}',\n"
        f"  '{theme}',\n"
        "]\n",
    )
    return LAUNCH
