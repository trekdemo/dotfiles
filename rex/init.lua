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
for key, direction in pairs({ h = "left", j = "down", k = "up", l = "right" }) do
	rex.bind("alt+" .. key, navigation.move(key, direction))
end
rex.bind("alt+enter", "pane.zoom")

-- ---------------------------------------------------------------------
-- Floating apps
-- ---------------------------------------------------------------------
local floating = require("lib.floating")

floating.action("lazygit", "Open lazygit")
rex.bind("ctrl+a>g", "lazygit")

floating.action("lazydocker", "Open lazydocker")
rex.bind("ctrl+a>d", "lazydocker")

rex.bind("ctrl+a>y", "yazi")
floating.action("yazi", "Open yazi")

rex.bind("ctrl+a>p", "gh_dash")
floating.action("gh_dash", "Open gh dash", { command = { "gh", "dash" } })

-- Pick a JANE Code task and open it in the browser (script: bin/jane-tasks).
floating.action("jane_tasks", "Open JANE tasks", {
	command = os.getenv("HOME") .. "/.config/rex/bin/jane-tasks",
	label = "JANE tasks",
	size = { 0.5, 0.8 },
})
rex.bind("ctrl+a>j", "jane_tasks")

-- ---------------------------------------------------------------------
-- Claude
-- ---------------------------------------------------------------------
require("claude") -- registers new_claude_session
rex.bind("alt+space", "new_claude_session")
