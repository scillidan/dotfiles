"""Paths used by the theme helper."""

from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DOTFILES = ROOT.parents[1]
DATA = ROOT / "data"
CONFIG = DATA / "themes.toml"
STATE = DATA / "state"
