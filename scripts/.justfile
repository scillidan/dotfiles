# Theme switching for the *-themes.sh wrappers in this directory.
set quiet := true

default: list

# Apps that switch automatically, and whether their config was found.
list:
    uv run --no-project python "{{justfile_directory()}}/lib/themes.py" list

# Mode, colour names, files and env values for the given apps (all when omitted).
config *apps:
    uv run --no-project python "{{justfile_directory()}}/lib/themes.py" config {{apps}}
