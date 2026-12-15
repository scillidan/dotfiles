local wezterm = require("wezterm")
local act = wezterm.action

local module = {}

-- https://github.com/wezterm/wezterm/discussions/3541
function module.apply_to_config(config)
  config.mouse_bindings = {
    { event = { Down = { streak = 1, button = "Right" } }, mods = "NONE",
      action = wezterm.action_callback(function(window, pane)
        local has_selection = window:get_selection_text_for_pane(pane) ~= ""
        if has_selection then
          window:perform_action(act.CopyTo("ClipboardAndPrimarySelection"), pane)
          window:perform_action(act.ClearSelection, pane)
        else
          window:perform_action(act({ PasteFrom = "Clipboard" }), pane)
        end
      end),
    },
    { event = { Down = { streak = 1, button = "Left" } }, mods = "CTRL", action = act.Nop },
    { event = { Up = { streak = 1, button = "Left" } }, mods = "NONE", action = act.CompleteSelection("ClipboardAndPrimarySelection") },
    { event = { Up = { streak = 1, button = "Left" } }, mods = "CTRL", action = act.OpenLinkAtMouseCursor },
  }
end

return module
