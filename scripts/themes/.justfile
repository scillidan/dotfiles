set quiet := true

default: list

# Apps that switch automatically, and whether their config was found.
list:
    uv run --no-project python "{{justfile_directory()}}/lib/theme.py" list
