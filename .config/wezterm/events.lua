local wezterm = require("wezterm")
local act = wezterm.action
local themes = require("themes-switch")

local module = {}

function module.apply_to_config(_)
	wezterm.on("trigger-vim-with-scrollback", function(window, pane)
		local text = pane:get_lines_as_text(pane:get_dimensions().scrollback_rows)
		local name = os.tmpname()
		local f = io.open(name, "w+")
		f:write(text)
		f:flush()
		f:close()
		window:perform_action(
			act.SpawnCommandInNewWindow({
				args = { "vim", name },
			}),
			pane
		)
		wezterm.sleep_ms(1000)
		os.remove(name)
	end)
	wezterm.on("format-tab-title", function(tab)
		local title = tab.active_pane.title
		if title:match("[\\/]") then
			title = title:gsub(".*[\\/]", "")
		end
		return title
	end)
	wezterm.on("window-config-reloaded", function(window)
		themes.sync(window)
	end)
	wezterm.on("update-status", function(window)
		themes.sync(window)
	end)
end

return module
