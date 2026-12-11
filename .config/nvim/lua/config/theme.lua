-- Theme switching for Neovim.
-- Wrappers live in Share/dotfiles/scripts; this file reads the generated
-- appearance file and calls lib/themes.py to cycle.
local M = {}

local dotfiles = (vim.env.USERHOME or vim.env.HOME or "") .. "/Share/dotfiles"
local appearance_file = dotfiles .. "/scripts/data/state/appearance"
local themes_script = dotfiles .. "/scripts/lib/themes.py"
local is_windows = vim.fn.has("win32") == 1
local last_appearance
local schemes = {}

local function python()
	return is_windows and "python" or "python3"
end

local function command_args(command)
	if is_windows then
		return { "cmd.exe", "/c", python(), themes_script, command }
	end
	return { python(), themes_script, command }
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

local function saved_appearance()
	local ok, lines = pcall(vim.fn.readfile, appearance_file)
	if not ok then
		return
	end
	local appearance = lines[1]
	if appearance == "dark" or appearance == "light" then
		return appearance
	end
end

local function run(command)
	local result = vim.system(command_args(command), { text = true }):wait()
	if result.code ~= 0 then
		vim.notify("themes: " .. vim.trim(result.stderr), vim.log.levels.ERROR)
		return
	end
	local appearance = saved_appearance()
	if appearance then
		last_appearance = appearance
		apply(appearance)
	end
end

function M.cycle()
	run("cycle")
end

function M.setup(opts)
	schemes = { dark = opts and opts.dark, light = opts and opts.light }
	if not schemes.dark or not schemes.light then
		vim.notify(
			"themes: setup({ dark = ..., light = ... }) required",
			vim.log.levels.ERROR
		)
		return
	end
	-- Seed data/state/appearance on a fresh checkout.
	if not saved_appearance() then
		vim.system(command_args("apply"), { text = true }):wait()
	end
	last_appearance = saved_appearance() or "dark"
	apply(last_appearance)

	local timer = vim.uv.new_timer()
	timer:start(
		1000,
		1000,
		vim.schedule_wrap(function()
			local appearance = saved_appearance()
			if appearance and appearance ~= last_appearance then
				last_appearance = appearance
				apply(appearance)
			end
		end)
	)
end

return M
