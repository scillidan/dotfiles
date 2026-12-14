"""Entry point: python theme.py <action> [--theme system|dark|light]."""

import sys

from cli import main

if __name__ == "__main__":
    main(sys.argv[1:])
