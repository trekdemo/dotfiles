-- TUI apps that open in a centred floating pane.

local floating = require("lib.floating")

floating.action("lazygit", "Open lazygit")
floating.action("lazydocker", "Open lazydocker")
floating.action("yazi", "Open yazi")
floating.action("gh_dash", "Open gh dash", { command = { "gh", "dash" } })

-- Pick a JANE Code task and open it in the browser (script: bin/jane-tasks).
floating.action("jane_tasks", "Open JANE tasks", {
	command = os.getenv("HOME") .. "/.config/rex/bin/jane-tasks",
	label = "JANE tasks",
	size = { 0.5, 0.8 },
})
