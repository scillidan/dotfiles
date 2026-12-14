"""Neovim reads themes.toml and the OS appearance."""

import os

from paths import DOTFILES

NAME = "nvim"
KIND = "live"
MECHANISM = "themes.toml mode + OS appearance"
CONFIG = os.path.join(DOTFILES, ".config", "nvim", "lua", "config", "theme.lua")


def detect():
    return os.path.isfile(CONFIG)


def config_lines(value):
    return [f"config:  {CONFIG}"]
