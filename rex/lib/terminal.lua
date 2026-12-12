-- Helpers for calling methods on Rex terminal blocks.

---@diagnostic disable: undefined-global

local M = {}

M.creator = "com.superlogical.terminal"
M.shell_flavor = "com.superlogical.terminal.shell"

-- The foreground process of `block_id` ({ name, cwd, ... }), or nil.
function M.foreground(block_id)
	return rex.block.call(M.creator, "process", { block_id = block_id }).foreground
end

-- The directory of the foreground process in `block_id`, or "" if unknown.
-- The shell doesn't report its directory (OSC 7), so the terminal's `pwd` is
-- empty; the foreground process's cwd is the reliable source.
function M.cwd(block_id)
	local foreground = M.foreground(block_id)
	return foreground and foreground.cwd or ""
end

-- Type `data` into `block_id` as if the user had typed it.
function M.write(block_id, data)
	rex.block.call(M.creator, "write", { block_id = block_id, data = data })
end

-- The size of `block_id`: { columns, rows, cell_width_px, ... }.
function M.size(block_id)
	return rex.block.call(M.creator, "size", { block_id = block_id })
end

return M
