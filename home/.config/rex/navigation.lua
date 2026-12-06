-- Move between panes with opt+hjkl. When there is no pane in that direction,
-- the key goes to the terminal instead (returning false hands it over
-- unchanged), like Ghostty's `performable:` bindings.
--
-- Inside Neovim, smart-splits.nvim owns <A-hjkl>. Rex has no option-as-alt
-- setting, so a passed-through key arrives as `˙` etc.; write the Meta
-- sequence (ESC + key) ourselves, as Ghostty's `esc:h` did.

---@diagnostic disable: undefined-global

local terminal = require("lib.terminal")

local M = {}

M.directions = { h = "left", j = "down", k = "up", l = "right" }

-- A key handler that moves focus towards `direction`, or sends ESC + `key`
-- to Neovim.
function M.move(key, direction)
	return function(ctx)
		local foreground = terminal.foreground(ctx.block_id)
		if foreground and foreground.name == "nvim" then
			terminal.write(ctx.block_id, "\27" .. key)
			return true
		end

		-- focus_direction succeeds without bumping the revision when nothing lies that way.
		local before = rex.session.view({ session_id = ctx.session_id }).revision
		local after = rex.session.focus_direction({ session_id = ctx.session_id, direction = direction }).revision
		return after ~= before
	end
end

return M
