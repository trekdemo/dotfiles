-- Claude sessions as cards: fixed-width floating panes that stack to the
-- right, each overlapping the one before.

---@diagnostic disable: undefined-global

local floating = require("lib.floating")
local layout = require("lib.layout")

local card = {
	label = "Claude",
	columns = 100, -- width of each card, in terminal columns
	step = 5, -- how far each new card sits right of the last, in columns
	height = 0.9, -- fraction of the window's height
}

rex.action({
	name = "new_claude_session",
	title = "New Claude session",
	run = function(ctx)
		local prompt = rex.ui.input({
			title = "prompt>",
			placeholder = "Build...",
			value = "",
			confirm = "Launch Claude",
		})
		if prompt == nil then
			return
		end

		-- ~/.local/bin (where claude lives) is only added to PATH in .zshrc,
		-- so run it through an interactive login shell to get the full
		-- environment. The prompt goes in as "$1", not spliced into the
		-- script, so it needs no quoting.
		local command = { "zsh", "-lic", 'exec claude "$@"', "claude" }
		if prompt ~= "" then
			table.insert(command, prompt)
		end

		local view = rex.session.view({ session_id = ctx.session_id })
		local window_id, bounds = layout.stacked_bounds(ctx, view, card)

		floating.open(ctx, { command = command, label = card.label, bounds = bounds, window_id = window_id })
	end,
})
