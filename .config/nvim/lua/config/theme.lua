local M = {}

local home = vim.env.TERMINAL_THEME_SWITCH_HOME
if not home or home == "" then
  local userhome = vim.env.USERHOME or vim.env.HOME or ""
  if vim.fn.has("win32") == 1 then
    home = userhome .. "\\Share\\projs\\terminal-theme-switch"
  else
    home = userhome .. "/Share/projs/terminal-theme-switch"
  end
end

local integration
local ok, mod = pcall(dofile, home .. "/integrations/nvim.lua")
if ok then
  integration = mod
else
  vim.notify("terminal-theme-switch: " .. tostring(mod), vim.log.levels.ERROR)
end

function M.cycle()
  if integration then
    integration.cycle()
  end
end

function M.setup(opts)
  if integration then
    integration.setup(vim.tbl_extend("force", { home = home }, opts or {}))
  end
end

return M
