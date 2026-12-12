-- Claude sessions in a split beside the focused pane, along whichever side
-- of it is longer.

---@diagnostic disable: undefined-global

local terminal = require("lib.terminal")

local label = "Claude"

-- 'horizontal' (side by side) when the pane is wider than it is tall,
-- 'vertical' (one above the other) otherwise. Compared in pixels, since a
-- cell is roughly twice as tall as it is wide.
local function best_fit_direction(block_id)
	local size = terminal.size(block_id)
	local width = size.columns * size.cell_width_px
	local height = size.rows * size.cell_height_px
	return width >= height and "horizontal" or "vertical"
end

rex.action({
	name = "new_claude_session",
	title = "New Claude session",
	run = function(ctx)
		-- ~/.local/bin (where claude lives) is only added to PATH in .zshrc,
		-- so run it through an interactive login shell to get the full
		-- environment.
		local command = { "zsh", "-lic", 'exec claude "$@"', "claude" }

		rex.session.new_split({
			session_id = ctx.session_id,
			anchor_id = ctx.block_id,
			direction = best_fit_direction(ctx.block_id),
			side = "after",
			layout = {
				block = {
					flavor = terminal.shell_flavor,
					label = label,
					options = { command = command, cwd = terminal.cwd(ctx.block_id) },
				},
			},
			focus = true,
		})
	end,
})
