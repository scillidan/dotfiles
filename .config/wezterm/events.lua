local wezterm = require("wezterm")
local act = wezterm.action
local themes = require("themes-switch")

local module = {}

-- os.tmpname() on Windows often returns a root-level path (e.g. \sXXXX.tmp)
-- that a non-elevated user cannot write. Use an explicit temp dir instead.
local function temp_scrollback_path()
  local dir = os.getenv("TEMP") or os.getenv("TMP") or "."
  dir = dir:gsub("\\", "/")
  dir = dir:gsub("/+$", "")
  return string.format(
    "%s/wezterm-scrollback-%d-%d.txt",
    dir,
    os.time(),
    math.random(100000, 999999)
  )
end

function module.apply_to_config(_)
  -- https://wezterm.org/config/lua/wezterm/on.html#example-opening-whole-scrollback-in-vim
  wezterm.on("trigger-vim-with-scrollback", function(window, pane)
    local text = pane:get_lines_as_text(pane:get_dimensions().scrollback_rows)
    local name = temp_scrollback_path()
    local f, err = io.open(name, "w+")
    if not f then
      wezterm.log_error("trigger-vim-with-scrollback: " .. tostring(err))
      pcall(function()
        window:toast_notification("WezTerm", "Cannot write scrollback: " .. tostring(err), nil, 4000)
      end)
      return
    end
    f:write(text)
    f:flush()
    f:close()
    window:perform_action(
      act.SpawnCommandInNewWindow({
        args = { "vim", name },
      }),
      pane
    )
    -- Official example's "wait long enough" hack; blocks this callback ~1s.
    -- Drop these two lines if you don't mind leaving the temp file around.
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
