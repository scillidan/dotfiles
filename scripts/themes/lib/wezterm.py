"""WezTerm reads themes.toml and its own window appearance."""

import os

from paths import DOTFILES

NAME = "wezterm"
KIND = "live"
MECHANISM = "themes.toml mode + window appearance"
CONFIG = os.path.join(DOTFILES, ".config", "wezterm", "wezterm.lua")


def detect():
    return os.path.isfile(CONFIG)


def config_lines(value):
    return [f"config:  {CONFIG}"]
