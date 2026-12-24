local wezterm = require("wezterm")
local act = wezterm.action
local themes = require("themes-switch")

local module = {}

-- QuickSelect patterns: tmux-thumbs replacement.
local quick_select_url_patterns = {
  [=[(?:https?://|git@|git://|ssh://|ftp://|file://)\S+]=],
  [=[\[[^]]*\]\(([^)]+)\)]=],
}
local quick_select_path_patterns = {
  [=[[A-Za-z]:[\\/][^\s:]+(?::\d+){0,2}]=],
  [=[(?:~|\.{1,2})?/[^\s:]+(?::\d+){0,2}]=],
  [=[[\w./\\-]+\.[A-Za-z0-9]+(?::\d+){0,2}]=],
}

function module.apply_to_config(config)
  -- Add Windows paths and PDFs to WezTerm's built-in QuickSelect patterns.
  config.quick_select_patterns = {
    [=[[A-Za-z]:[\\/][^\s:]+(?::\d+){0,2}]=],
    [=[\S+\.pdf]=],
  }
  config.disable_default_key_bindings = true
  config.leader = { key = "a", mods = "CTRL", timeout_milliseconds = 1000 }
  config.keys = {
    { key = "F11", mods = "NONE", action = wezterm.action.ToggleFullScreen },
    { key = "f", mods = "LEADER|SHIFT", action = wezterm.action.ToggleFullScreen },
    { key = "w", mods = "CTRL|SHIFT|ALT", action = wezterm.action.CloseCurrentTab({ confirm = false }) },
    { key = "F", mods = "CTRL|SHIFT", action = act.Search("CurrentSelectionOrEmptyString") },
    { key = "O", mods = "CTRL|SHIFT",
      action = act.QuickSelectArgs({
        label = "open url",
        patterns = quick_select_url_patterns,
        action = wezterm.action_callback(function(window, pane)
          local url = window:get_selection_text_for_pane(pane)
          if url and url ~= "" then
            wezterm.open_with(url)
          end
        end),
      }),
    },
    { key = "P", mods = "CTRL|SHIFT",
      action = act.QuickSelectArgs({
        label = "copy path",
        patterns = quick_select_path_patterns,
        action = wezterm.action_callback(function(window, pane)
          window:perform_action(act.CopyTo("ClipboardAndPrimarySelection"), pane)
        end),
      }),
    },
    { key = "S", mods = "CTRL|SHIFT", action = act.QuickSelect },
    { key = "Space", mods = "CTRL|SHIFT", action = act.QuickSelect },
    { key = "X", mods = "CTRL|SHIFT", action = act.ActivateCopyMode },
    { key = "C", mods = "CTRL|SHIFT", action = wezterm.action.CopyTo("Clipboard") },
    { key = "Insert", mods = "CTRL", action = wezterm.action.CopyTo("Clipboard") },
    { key = "Insert", mods = "SHIFT", action = wezterm.action.PasteFrom("Clipboard") },
    { key = "v", mods = "CTRL", action = wezterm.action.PasteFrom("Clipboard") },
    { key = "t", mods = "CTRL|SHIFT", action = wezterm.action.SpawnTab("CurrentPaneDomain") },
    { key = "n", mods = "CTRL|SHIFT", action = wezterm.action.SpawnWindow },
    { key = "h", mods = "CTRL|ALT", action = wezterm.action.ActivateTabRelative(-1) },
    { key = "l", mods = "CTRL|ALT", action = wezterm.action.ActivateTabRelative(1) },
    { key = "H", mods = "CTRL|ALT", action = wezterm.action.MoveTabRelative(-1) },
    { key = "L", mods = "CTRL|ALT", action = wezterm.action.MoveTabRelative(1) },
    { key = "f", mods = "ALT", action = wezterm.action.SendString("bash fzf-files.sh\r") },
    { key = "g", mods = "ALT", action = wezterm.action.SendString("bash fzf-ripgrep.sh\r") },
    { key = "g", mods = "CTRL|ALT", action = wezterm.action.SendString('bash fzf-ripgrep.sh "$USERHOME/Share/files"\r') },
    { key = "a", mods = "ALT", action = wezterm.action.SendString("bash fzf-txt.sh aliases\r") },
    { key = "b", mods = "ALT", action = wezterm.action.SendString("bash fzf-txt.sh bookmarks\r") },
    { key = "t", mods = "ALT", action = wezterm.action.SendString("bash fzf-txt.sh cheatsheets\r") },
    { key = "c", mods = "ALT", action = wezterm.action.SendString("bash fzf-txt.sh commands\r") },
    { key = "s", mods = "ALT", action = wezterm.action.SendString("bash fzf-txt.sh shortcuts\r") },
    { key = "b", mods = "CTRL|ALT", action = wezterm.action.SendString("bash fzf-txt.sh bookmarks-search\r") },
    { key = "c", mods = "CTRL|ALT", action = wezterm.action.SendString("bash fzf-txt.sh commands-run\r") },
    { key = "z", mods = "ALT", action = wezterm.action.SendString("tere-zoxide\r") },
    { key = "y", mods = "ALT", action = wezterm.action.SendString("yazi-cd\r") },
    { key = "g", mods = "LEADER", action = wezterm.action.SpawnCommandInNewTab({ args = { "lazygit" } }) },
    -- Shift+Enter -> CSI-u sequence so opencode can tell it apart from Enter
    { key = "Enter", mods = "SHIFT", action = wezterm.action.SendString("\x1b[13;2u") },
    -- https://wezterm.org/config/lua/wezterm/on.html#example-opening-whole-scrollback-in-vim
    { key = "E", mods = "CTRL|SHIFT", action = act.EmitEvent("trigger-vim-with-scrollback") },
    -- https://github.com/wezterm/wezterm/discussions/3779
    { key = "l", mods = "CTRL|SHIFT|ALT",
      action = wezterm.action_callback(function(_, pane)
        local tab = pane:tab()
        local panes = tab:panes_with_info()
        if #panes == 1 then
          pane:split({ direction = "Right", size = 0.5 })
          return
        end
        local zoomed
        for _, p in ipairs(panes) do
          if p.is_zoomed then zoomed = p.pane break end
        end
        if zoomed then
          tab:set_zoomed(false)
          if zoomed == panes[1].pane then panes[2].pane:activate() end
        else
          panes[1].pane:activate()
          tab:set_zoomed(true)
        end
      end)
    },
    -- https://gist.github.com/quangIO/556fa4abca46faf40092282d0c11a367
    { key = "C", mods = "LEADER|SHIFT", action = wezterm.action_callback(themes.toggle) },
    { key = "c", mods = "LEADER", action = wezterm.action({ SpawnTab = "CurrentPaneDomain" }) },
    { key = "7", mods = "LEADER|SHIFT", action = wezterm.action({ CloseCurrentTab = { confirm = true } }) },
    { key = "a", mods = "LEADER|CTRL", action = wezterm.action({ SendString = "\x01" }) },
    { key = "c", mods = "CTRL", action = wezterm.action({ SendString = "\x03" }) },
    { key = "d", mods = "CTRL", action = wezterm.action({ SendString = "\x04" }) },
    { key = "z", mods = "CTRL", action = wezterm.action({ SendString = "\x1a" }) },
    { key = "\\", mods = "CTRL", action = wezterm.action({ SendString = "\x1c" }) },
    { key = "]", mods = "CTRL", action = wezterm.action({ SendString = "\x1d" }) },
    { key = "6", mods = "CTRL", action = wezterm.action({ SendString = "\x1e" }) },
    { key = "/", mods = "CTRL", action = wezterm.action({ SendString = "\x1f" }) },
  }
  if wezterm.target_triple == "x86_64-pc-windows-msvc" then
    table.insert(config.keys, { key = "e", mods = "ALT", action = act.SendString("bash fzf-es.sh\r") })
  end
end

return module
