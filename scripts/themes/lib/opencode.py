"""OpenCode: the appearance goes into an environment variable."""

import json
import shutil

import config

NAME = "opencode"
KIND = "launcher"
MECHANISM = "OPENCODE_CLI_CONFIG_CONTENT"


def detect():
    return shutil.which("opencode") is not None


def content(value):
    theme = {"name": config.name(NAME, value), "mode": value}
    return json.dumps({"theme": theme}, separators=(",", ":"))


def config_lines(value):
    return [f"env:     OPENCODE_CLI_CONFIG_CONTENT={content(value)}"]


def prepare(value):
    return content(value)
