"""eilmeldung: a generated config dir passed with -c."""

import os

import config
from fs import link_dir, write_atomic
from paths import STATE
from toml import set_keys

NAME = "eilmeldung"
KIND = "launcher"
MECHANISM = "-c state/eilmeldung"


def config_dir():
    xdg = os.environ.get("XDG_CONFIG_HOME")
    if xdg:
        return os.path.join(xdg, "eilmeldung")
    home = os.path.join(os.path.expanduser("~"), ".config", "eilmeldung")
    if os.path.isfile(os.path.join(home, "config.toml")):
        return home
    if os.name == "nt":
        base = os.environ.get("APPDATA", str(os.path.expanduser("~/AppData/Roaming")))
        return os.path.join(base, "christo-auer", "eilmeldung", "config")
    return home


def detect():
    return os.path.isfile(os.path.join(config_dir(), "config.toml"))


def config_lines(value):
    overlay = os.path.join(STATE, "eilmeldung")
    return [
        f"config:  {os.path.join(config_dir(), 'config.toml')}",
        f"overlay: {overlay}",
        f"args:    -c {overlay}",
    ]


def prepare(value):
    source = os.path.join(config_dir(), "config.toml")
    if not os.path.isfile(source):
        raise SystemExit(f"eilmeldung: cannot find {source}")
    with open(source, encoding="utf-8-sig") as file:
        text = file.read()
    real = os.path.dirname(os.path.realpath(source))
    overlay = os.path.join(STATE, "eilmeldung")
    os.makedirs(overlay, exist_ok=True)
    write_atomic(
        os.path.join(overlay, "config.toml"),
        set_keys(text, "theme", {"base16_theme": config.name(NAME, value)}),
    )
    if os.path.isdir(os.path.join(real, "themes")):
        link_dir(os.path.join(overlay, "themes"), os.path.join(real, "themes"))
    return overlay
