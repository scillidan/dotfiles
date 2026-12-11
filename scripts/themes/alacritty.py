"""Alacritty: a theme file imported through --option general.import."""

import os
import shutil

import config
from fs import replace
from paths import DOTFILES, STATE

NAME = "alacritty"
KIND = "launcher"
MECHANISM = "--option general.import=['state/alacritty.toml']"
THEMES = os.path.join(DOTFILES, ".config", "alacritty", "themes")
USER_CONFIG = os.path.join(DOTFILES, ".config", "alacritty", "alacritty.toml")
IMPORT = os.path.join(STATE, "alacritty.toml")


def detect():
    return os.path.isdir(THEMES) and os.path.isfile(USER_CONFIG)


def config_lines(value):
    return [
        f"themes:  {THEMES}",
        f"config:  {USER_CONFIG}",
        f"import:  {IMPORT}",
        f"args:    --config-file {USER_CONFIG} --option general.import=['{IMPORT}']",
    ]


def prepare(value):
    source = os.path.join(THEMES, config.name(NAME, value))
    if not os.path.isfile(source):
        raise SystemExit(f"alacritty: cannot find theme {source}")
    os.makedirs(STATE, exist_ok=True)
    temporary = os.path.join(STATE, f".alacritty.toml.{os.getpid()}.tmp")
    shutil.copyfile(source, temporary)
    replace(temporary, IMPORT)
    return IMPORT
