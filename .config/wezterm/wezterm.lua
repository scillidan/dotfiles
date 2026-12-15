local wezterm = require("wezterm")
package.path = wezterm.config_dir .. "/?.lua;" .. package.path

local themes = require("themes-switch")
local keys = require("keys")
local mouse = require("mouse")
local events = require("events")

local config = wezterm.config_builder()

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
    new_tab_hover = { italic = false, fg_color = "#e2e8f0", bg_color = "#000000" }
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
config.default_cwd = os.getenv("USERHOME") .. "/Downloads"
-- For Windows
if wezterm.target_triple == "x86_64-pc-windows-msvc" then
  config.default_prog = {
    "cmd.exe",
    "/k",
    os.getenv("USERHOME") .. "\\Share\\dotfiles_win\\.config\\clink\\init.cmd",
  }
end
themes.apply_to_config(config)
keys.apply_to_config(config)
mouse.apply_to_config(config)
events.apply_to_config(config)
return config
