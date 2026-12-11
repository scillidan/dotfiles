-- Theme switching for Neovim.
-- Reads the mode and colour names from Share/dotfiles/scripts/themes/data/themes.toml.
-- In system mode it asks the OS: the registry on Windows, the portal on Linux.
local M = {}

local dotfiles = (vim.env.USERHOME or vim.env.HOME or "") .. "/Share/dotfiles"
local themes_config = dotfiles .. "/scripts/themes/data/themes.toml"
local is_windows = vim.fn.has("win32") == 1

local last_appearance
local schemes = {}

local function theme_name(app, which)
	local file = io.open(themes_config, "r")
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
		return override ~= "" and override or nil
	end
	return global ~= "" and global or nil
end

local function read_mode()
	local file = io.open(themes_config, "r")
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

local function os_appearance()
	local args
	if is_windows then
		args = {
			"reg", "query",
			[[HKCU\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize]],
			"/v", "AppsUseLightTheme",
		}
	else
		args = {
			"gdbus", "call", "--session",
			"--dest", "org.freedesktop.portal.Desktop",
			"--object-path", "/org/freedesktop/portal/desktop",
			"--method", "org.freedesktop.portal.Settings.ReadOne",
			"org.freedesktop.appearance", "color-scheme",
		}
	end
	local ok, result = pcall(function()
		return vim.system(args, { text = true }):wait()
	end)
	if not ok or result.code ~= 0 or not result.stdout then
		return nil
	end
	if is_windows then
		if result.stdout:find("0x1") then
			return "light"
		end
		if result.stdout:find("0x0") then
			return "dark"
		end
	else
		if result.stdout:find("uint32 1") then
			return "dark"
		end
		if result.stdout:find("uint32 2") then
			return "light"
		end
	end
	return nil
end

local function current()
	local mode = read_mode()
	if mode ~= "system" then
		return mode
	end
	return os_appearance() or "dark"
end

local function apply(appearance)
	local scheme = schemes[appearance]
	if not scheme then
		return
	end
	if vim.g.colors_name == scheme and vim.o.background == appearance then
		return
	end
	vim.o.background = appearance
	vim.cmd.colorscheme(scheme)
end

function M.setup(opts)
	schemes = {
		dark = theme_name("nvim", "dark") or (opts and opts.dark),
		light = theme_name("nvim", "light") or (opts and opts.light),
	}
	if not schemes.dark or not schemes.light then
		vim.notify(
			"themes: setup({ dark = ..., light = ... }) required",
			vim.log.levels.ERROR
		)
		return
	end
	last_appearance = current()
	apply(last_appearance)

	local timer = vim.uv.new_timer()
	local ticks = 0
	local last_mode = read_mode()
	timer:start(
		1000,
		1000,
		vim.schedule_wrap(function()
			ticks = ticks + 1
			local mode = read_mode()
			local appearance
			if mode ~= "system" then
				appearance = mode
			elseif mode ~= last_mode or ticks % 10 == 0 then
				appearance = os_appearance() or last_appearance or "dark"
			else
				return
			end
			last_mode = mode
			if appearance ~= last_appearance then
				last_appearance = appearance
				apply(appearance)
			end
		end)
	)
end

return M
