local wezterm = require("wezterm")
local act = wezterm.action
local config = wezterm.config_builder()

-- Theme switching
local dotfiles = os.getenv("USERHOME") .. "/Share/dotfiles"
local theme_config = dotfiles .. "/scripts/themes/data/themes.toml"

local function theme_name(app, which)
	local file = io.open(theme_config, "r")
	if not file then
		return nil
	end
	local section
	local global
	local override
	local override_set = false
	for line in file:lines() do
		local header = line:match("^%s*%[([^%]]+)%]%s*$")
		if header then
			section = header
		else
			local value = line:match("^%s*" .. which .. '%s*=%s*"([^"]*)"')
			if value then
				if section == "themes." .. app then
					override, override_set = value, true
				elseif section == "themes" and not global then
					global = value
				end
			end
		end
	end
	file:close()
	if override_set then
		if override ~= "" then
			return override
		end
		return nil
	end
	if global and global ~= "" then
		return global
	end
	return nil
end

local dark_scheme = theme_name("wezterm", "dark")       -- nil = built-in palette
local light_scheme = theme_name("wezterm", "light") or "flexoki-light"

local function read_mode()
	local file = io.open(theme_config, "r")
	if not file then
		return "system"
	end
	local found = "system"
	for line in file:lines() do
		if line:match("^%s*%[") then
			break
		end
		local value = line:match('^%s*mode%s*=%s*"([^"]*)"')
		if value then
			found = value
			break
		end
	end
	file:close()
	if found == "dark" or found == "light" then
		return found
	end
	return "system"
end

local function sync(window)
	local mode = read_mode()
	local appearance = mode
	if mode == "system" then
		appearance = window:get_appearance():find("Dark") and "dark" or "light"
	end
	local scheme = appearance == "light" and light_scheme or dark_scheme
	local overrides = window:get_config_overrides() or {}
	if overrides.color_scheme ~= scheme then
		overrides.color_scheme = scheme
		window:set_config_overrides(overrides)
	end
end

local NEXT_MODE = { system = "dark", dark = "light", light = "system" }

-- Write the next mode to themes.toml and apply it now.
local function cycle_mode()
	local file = io.open(theme_config, "r")
	if not file then
		return
	end
	local text = file:read("a")
	file:close()
	local target = NEXT_MODE[read_mode()] or "dark"
	local newline = text:find("\r\n", 1, true) and "\r\n" or "\n"
	local out = {}
	local replaced = false
	for line in (text .. newline):gmatch("(.-)" .. newline) do
		if not replaced and line:match("^%s*mode%s*=") then
			line = line:gsub('"[^"]*"', '"' .. target .. '"', 1)
			replaced = true
		end
		out[#out + 1] = line
	end
	if not replaced then
		return
	end
	file = io.open(theme_config, "w")
	if not file then
		return
	end
	file:write(table.concat(out, newline))
	file:close()
end

-- QuickSelect patterns: tmux-thumbs replacement.
local quick_select_url_patterns = {
	[=[https?://[^\s"'<>]+]=],
}
local quick_select_path_patterns = {
	[=[[A-Za-z]:[\\/][^\s:]+(?::\d+){0,2}]=],
	[=[(?:~|\.{1,2})?/[^\s:]+(?::\d+){0,2}]=],
	[=[[\w./\\-]+\.[A-Za-z0-9]+(?::\d+){0,2}]=],
}
-- Add Windows paths and PDFs to WezTerm's built-in QuickSelect patterns.
config.quick_select_patterns = {
	[=[[A-Za-z]:[\\/][^\s:]+(?::\d+){0,2}]=],
	[=[\S+\.pdf]=],
}

config.color_scheme = dark_scheme
config.colors = {
	tab_bar = {
		active_tab = {
			intensity = "Normal",
			underline = "None",
			italic = false,
			strikethrough = false,
			fg_color = "#f8fafc",
			bg_color = "#000000",
		},
		inactive_tab_hover = { italic = false, fg_color = "#e2e8f0", bg_color = "#000000" },
		new_tab_hover = {	italic = false, fg_color = "#e2e8f0", bg_color = "#000000" }
	}
}
config.font = wezterm.font_with_fallback({ "Sarasa Term SC Nerd" })
config.font_size = 10.0
-- https://help.gnome.org/users/gnome-terminal/stable/app-terminal-sizes.html.en
config.initial_cols = 152
config.initial_rows = 42
config.scrollback_lines = 10000
config.default_cursor_style = "SteadyBlock"
config.window_background_opacity = 1
config.window_close_confirmation = "NeverPrompt"
config.window_decorations = "NONE"
config.window_frame = {
	font = wezterm.font_with_fallback({ "Sarasa Term SC Nerd" }),
	font_size = 9.0,
	active_titlebar_bg = "#000000",
	active_titlebar_fg = "#f8fafc",
	inactive_titlebar_bg = "#0f172a",
	inactive_titlebar_fg = "#f8fafc",
	active_titlebar_border_bottom = "#0000ff",
	inactive_titlebar_border_bottom = "#1e3a8a",
	button_bg = "#000000",
	button_fg = "#f8fafc",
	button_hover_bg = "#1a1a1a",
	button_hover_fg = "#f8fafc",
}
config.window_padding = {
	left = 5,
	right = 5,
	top = 5,
	bottom = 5,
}
config.hide_tab_bar_if_only_one_tab = true
config.show_tab_index_in_tab_bar = false
config.tab_bar_at_bottom = true
config.tab_max_width = 25
config.unzoom_on_switch_pane = true
config.use_fancy_tab_bar = false
config.warn_about_missing_glyphs = false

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
  { key = "b", mods = "ALT", action = wezterm.action.SendString("bash fzf-txt.sh bookmarks\r") },
  { key = "t", mods = "ALT", action = wezterm.action.SendString("bash fzf-txt.sh cheatsheets\r") },
  { key = "c", mods = "ALT", action = wezterm.action.SendString("bash fzf-txt.sh commands\r") },
  { key = "s", mods = "ALT", action = wezterm.action.SendString("bash fzf-txt.sh shortcuts\r") },
  { key = "b", mods = "CTRL|ALT", action = wezterm.action.SendString("bash fzf-txt.sh bookmarks-search\r") },
  { key = "c", mods = "CTRL|ALT", action = wezterm.action.SendString("bash fzf-txt.sh commands-run\r") },
  { key = "z", mods = "ALT", action = wezterm.action.SendString("tere-zoxide\r") },
	{ key = "y", mods = "ALT", action = wezterm.action.SendString("yazi-cd\r") },
	{ key = "g", mods = "LEADER",	action = wezterm.action.SpawnCommandInNewTab({ args = { "lazygit" } }) },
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
				pane:split({
					direction = "Right",
					size = 0.5,
				})
			elseif not panes[1].is_zoomed then
				panes[1].pane:activate()
				tab:set_zoomed(true)
			elseif panes[1].is_zoomed then
				tab:set_zoomed(false)
				panes[2].pane:activate()
			end
		end),
	},
	-- https://gist.github.com/quangIO/556fa4abca46faf40092282d0c11a367
	{ key = "C", mods = "LEADER|SHIFT",
		action = wezterm.action_callback(function(window)
			cycle_mode()
			sync(window)
			local mode = read_mode()
			local appearance
			if mode == "system" then
				appearance = window:get_appearance():find("Dark") and "dark" or "light"
			else
				appearance = mode
			end
			pcall(function()
				window:toast_notification(
					"Theme",
					mode .. " (" .. appearance .. ")",
					nil,
					2000
				)
			end)
		end),
	},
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

-- https://github.com/wezterm/wezterm/discussions/3541
config.mouse_bindings = {
	{	event = { Down = { streak = 1, button = "Right" } }, mods = "NONE",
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
	{	event = { Up = { streak = 1, button = "Left" } },	mods = "NONE", action = act.CompleteSelection("ClipboardAndPrimarySelection") },
	{	event = { Up = { streak = 1, button = "Left" } }, mods = "CTRL", action = act.OpenLinkAtMouseCursor }
}

config.default_cwd = os.getenv("USERHOME") .. "/Downloads"
-- For Windows
if wezterm.target_triple == "x86_64-pc-windows-msvc" then
  config.default_prog = {
    "cmd.exe",
    "/k",
    os.getenv("USERHOME") .. "\\Share\\dotfiles_win\\.config\\clink\\init.cmd",
  }
end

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
	sync(window)
end)
wezterm.on("update-status", function(window)
	sync(window)
end)

return config
