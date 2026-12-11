# Zellij on Windows — notes

Zellij 0.46.1 + WezTerm + Windows. Only verified facts and pitfalls that still apply.

## Layout

- WezTerm owns workspaces and tabs; Zellij runs one session per workspace.
- `Ctrl-a` is the WezTerm leader; `Ctrl-g` is the Zellij prefix.
- Do not use `Ctrl-h/j/k/l` for pane navigation: on a Windows console they are the same bytes as Backspace / Enter / Ctrl-L. Use the `Ctrl-g` modes or Alt combinations instead.
- Zellij mouse handling is off (`mouse_mode false`); selection belongs to the terminal.

## Entry points

| Command | Use |
|---|---|
| `zellij` | default layout, one shell in `~/Downloads` |
| `zellij --layout minimal` | same, plus the zjstatus bar |
| `zellij-session.sh .` | session named after the current directory |

- `zellij --session X` only attaches; it never creates a session. Creating one needs a real interactive terminal.
- Layouts: `default` / `minimal` / `two-panes`.

## Current config.kdl

- `default_shell "cmd.exe"`, `default_layout "default"`, `session_serialization true`, `serialize_pane_viewport false`, `tab_name_to_number false`, `default_tab_bar false`, `mouse_mode false`, `include "themes.kdl"`.
- keybinds: `Ctrl-g` enters Tmux mode; in Tmux mode `1..9` go to tabs; `shared` / `normal` / `move` each unbind `Ctrl-h/j/k/l`.

## Pitfalls (verified)

### Tab names

- Zellij 0.46 names a tab after the focused pane's title; with an unrenamed `cmd.exe` pane the tab shows `cmd.exe ...`.
- To rename from inside the pane, use Clink's `console.settitle(leaf)` (the global `console` table). Do not use `os.execute('title ...')`: Clink wraps the value in quotes and can mangle backslashes, showing `1:"Downloads"`.
- `clink.console` is nil in script context; `clink lua -e` runs without Clink's interactive tables, so probe from a `clink.onbeginedit` hook instead.
- Adding a pane to `default_tab_template` makes 0.46 rename the tab to `Tab #1` while `query-tab-names` still reports the authored name.

### Keys

- `Ctrl-Space` never reaches a pane (outer ConPTY drops NUL); use `Alt-/`.
- `unbind` only affects the current mode; `shared` / `normal` / `move` need their own unbinds.

### Panes and CLI

- `zellij action list-panes` returns an empty table when run from a keybind's `Run` pane.
- `new-pane --in-place` is rejected together with `--direction`.
- With several sessions, `zellij action` needs `--session`. Leftover `EXITED` sessions must be removed with `zellij delete-session <name>` (`kill-session` does not remove them).
- `zellij --layout swap` is not a session layout; it produces a session with no tabs.
- KDL only accepts `//` comments; a `#` line fails with `Failed to deserialize KDL node`.

### Mouse

- `HKCU\Console` has `QuickEdit = 1`: clicking pauses output, and a second click can kill the fullscreen program. Zellij's right-click menu is off; use the terminal's own selection and copy.

### Paste

- A multi-line paste is split into three separate `Write` actions (start marker, body, end marker) with no guaranteed order; nvim treats the markers as keys and shows garbage such as `+q4D73` on the first line. The file content stays correct.
- For `xterm-256color`, `t_BE` / `t_BR` / `t_PS` / `t_PE` / `t_BD` are empty; setting them in `init.lua` does not fix it.
- A broken paste leaves nvim in a dangling-paste state (neovim#10865); `p` / `P` stop working in that instance only.
- Workaround: edit multi-line text in a WezTerm tab (no Zellij in the path), then `:w` / `:r`.

### nvim

- `E1568: Terminal did not respond to DSR request for 'background' color`: nvim 0.12.6 asks the terminal for its background, but the query crosses cmd's ConPTY and Zellij and neither answers. Skip the query inside Zellij; do not change Zellij for this.

## TODO

- `swap.kdl` / preset layouts were removed; re-add only if actually used.
- Re-evaluate dropping the WezTerm layer once upstream fixes the Windows paste path (zellij #5333, #5335).
