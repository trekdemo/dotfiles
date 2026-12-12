-- Run programs in floating panes, in the focused pane's directory.

---@diagnostic disable: undefined-global

local layout = require("lib.layout")
local terminal = require("lib.terminal")

local M = {}

-- Open a floating pane running `spec.command` (an argv table) in the
-- directory of the pane `ctx` came from.
--
-- spec: command, label, bounds, window_id (optional; default: active window)
function M.open(ctx, spec)
	rex.session.new_layer({
		session_id = ctx.session_id,
		window_id = spec.window_id,
		bounds = spec.bounds,
		layout = {
			block = {
				flavor = terminal.shell_flavor,
				label = spec.label,
				options = { command = spec.command, cwd = terminal.cwd(ctx.block_id) },
			},
		},
		focus = true,
	})
end

-- Register action `name` that runs a program in a centred floating pane.
--
-- opts (all optional):
--   command  program to run, a string or an argv table (default: `name`)
--   label    pane label (default: `name`)
--   size     fraction of the window, number or { width, height } (default: 0.9)
function M.action(name, title, opts)
	opts = opts or {}
	local command = opts.command or name
	if type(command) == "string" then
		command = { command }
	end
	local bounds = layout.centred_bounds(opts.size or 0.9)

	rex.action({
		name = name,
		title = title,
		run = function(ctx)
			M.open(ctx, { command = command, label = opts.label or name, bounds = bounds })
		end,
	})
end

return M
