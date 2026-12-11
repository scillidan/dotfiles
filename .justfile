# Theme switching for the *-themes.sh wrappers in scripts/.
# Run from anywhere inside this repository.
set quiet := true

scripts := justfile_directory() + "/scripts"

default: list

# Apps that switch automatically, and whether their config was found.
list:
    uv run --no-project python "{{scripts}}/lib/themes.py" list

# Files, env values and colour names for the given apps (all when omitted).
config *apps:
    uv run --no-project python "{{scripts}}/lib/themes.py" config {{apps}}
