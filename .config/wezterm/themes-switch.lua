local module = {}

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

local dark_scheme = theme_name("wezterm", "dark") -- nil = built-in palette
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

-- Write the next mode to themes.toml.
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

function module.toggle(window)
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
    window:toast_notification("Theme", mode .. " (" .. appearance .. ")", nil, 2000)
  end)
end

module.sync = sync

function module.apply_to_config(config)
  config.color_scheme = dark_scheme
end

return module
