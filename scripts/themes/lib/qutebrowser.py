"""Qutebrowser reads themes.toml and the OS appearance."""

import os
from paths import DOTFILES

NAME = "qutebrowser"
KIND = "live"
MECHANISM = "themes.toml mode + OS appearance"
CONFIG = os.path.join(DOTFILES, ".config", "qutebrowser", "config.py")


def detect():
    return os.path.isfile(CONFIG)


def config_lines(value):
    return [f"config:  {CONFIG}"]
