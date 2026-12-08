default: sync

# sync src/ -> both targets
sync:
    uv run sync.py

# show what lives where
list:
    uv run sync.py list

# one-time: adopt snippets already sitting in the target dirs
init:
    uv run sync.py init
