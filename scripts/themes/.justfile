# Theme switching for the *-themes.sh wrappers in this directory.
set quiet := true

default: list

# Apps that switch automatically, and whether their config was found.
# Per-app details: <app>-themes.sh --config
list:
    uv run --no-project python "{{justfile_directory()}}/theme.py" list
