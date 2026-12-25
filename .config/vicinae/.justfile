set shell := ["sh", "-eu", "-c"]
# scripts are sh-only; on Windows just must call them through git bash too
set windows-shell := ["sh", "-eu", "-c"]

# Upstream info for the chosen lists (pkgs.txt + pkgs.<os>.txt): bundles into cache/, metadata into pkgs/
fetch *args:
    sh pkg.sh fetch {{args}}

# List fetched pkgs: PKG, the upstream's own platforms field, INSTALLED, TITLE
list *args:
    sh pkg.sh list {{args}}

# Fetch, then install into Vicinae's extension dir for that OS.
# --win / --linux / --macos is required; it also selects pkgs.<os>.txt
sync *args:
    sh pkg.sh sync {{args}}

# Remove pkgs: extension dirs, cache + metadata, and their lines in the lists
remove *args:
    sh pkg.sh remove {{args}}
