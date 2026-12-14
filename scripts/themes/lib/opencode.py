"""OpenCode: the appearance goes into an environment variable."""

import shutil

NAME = "opencode"
KIND = "launcher"
MECHANISM = "OPENCODE_CLI_CONFIG_CONTENT"


def detect():
    return shutil.which("opencode") is not None


def config_lines(value):
    return [f'env:     OPENCODE_CLI_CONFIG_CONTENT={{"theme":{{"mode":"{value}"}}}}']


def prepare(value):
    return value
