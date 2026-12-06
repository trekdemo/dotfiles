-- Rex config: https://www.superlogical.com/rex/docs/customize/config
-- Reload with `rex config reload`; validate with `rex config check`.
--
-- Modules load from this directory: require("lib.layout") is lib/layout.lua.
-- This file only wires them up and holds every key binding.

-- `rex` is a global Rex provides at load time; lua_ls doesn't know it.
---@diagnostic disable: undefined-global

-- ---------------------------------------------------------------------
-- Panes
-- ---------------------------------------------------------------------
local navigation = require("navigation")
rex.bind("alt+enter", "pane.zoom")

for key, direction in pairs(navigation.directions) do
	rex.bind("alt+" .. key, navigation.move(key, direction))
end

-- ---------------------------------------------------------------------
-- Floating apps
-- ---------------------------------------------------------------------
require("apps") -- registers lazygit, lazydocker, yazi, gh_dash, jane_tasks
rex.bind("ctrl+a>g", "lazygit")
rex.bind("ctrl+a>d", "lazydocker")
rex.bind("ctrl+a>y", "yazi")
rex.bind("ctrl+a>p", "gh_dash")
rex.bind("ctrl+a>j", "jane_tasks")

-- ---------------------------------------------------------------------
-- Claude
-- ---------------------------------------------------------------------
require("claude") -- registers new_claude_session
rex.bind("alt+space", "new_claude_session")
