-- Geometry for floating layers. Rex places layers with bounds
-- { x, y, w, h } given as fractions of the window's width and height.

---@diagnostic disable: undefined-global

local terminal = require("lib.terminal")

local M = {}

-- Bounds for a layer centred in the window. `size` is a fraction of the
-- window: one number for both sides, or { width, height }.
function M.centred_bounds(size)
	local w, h = size, size
	if type(size) == "table" then
		w, h = size[1], size[2]
	end
	return { (1 - w) / 2, (1 - h) / 2, w, h }
end

-- The rect ({ x, y, w, h }, window fractions) of `block_id` in a layout tree.
local function layout_rect(node, block_id)
	if node == nil then
		return nil
	end
	if node.block_id == block_id then
		return node.rect
	end
	if node.split then
		return layout_rect(node.split.before, block_id) or layout_rect(node.split.after, block_id)
	end
	return nil
end

-- The window holding `block_id` and the block's rect in it.
function M.locate_block(view, block_id)
	for _, window in ipairs(view.windows or {}) do
		for _, layer in ipairs(window.layers or {}) do
			local rect = layout_rect(layer.layout, block_id)
			if rect then
				return window, rect
			end
		end
	end
	return nil
end

-- Bounds for a new card in a stack of floating layers, like overlapping
-- playing cards. Returns the window to put it in and its bounds.
--
-- The card is `columns` terminal columns wide, placed `step` columns right
-- of the rightmost open layer labelled `label`, or centred when none is
-- open, and never past the window's right edge. Rex sizes layers in window
-- fractions, so the window's width in columns is worked out from the
-- focused block: its columns / its width fraction.
--
-- opts: label, columns, step, height (fraction of the window's height)
--
-- The window is nil (meaning the active window) when the focused block
-- can't be found in the view.
function M.stacked_bounds(ctx, view, opts)
	local window, rect = M.locate_block(view, ctx.block_id)
	if window == nil or rect == nil then
		-- No focused block to measure from: centre a half-width card in the active window.
		return nil, M.centred_bounds({ 0.5, opts.height })
	end
	local window_columns = terminal.size(ctx.block_id).columns / rect[3]

	local w = math.min(1, opts.columns / window_columns)
	local step = opts.step / window_columns
	local y = (1 - opts.height) / 2

	local labels = {}
	for _, block in ipairs(window.blocks or {}) do
		labels[block.block_id] = block.label
	end

	local x
	for _, layer in ipairs(window.layers or {}) do
		local top_block = layer.layout and layer.layout.block_id
		if layer.kind == "floating" and labels[top_block] == opts.label then
			x = math.max(x or 0, layer.bounds[1] + step)
		end
	end
	x = math.min(x or (1 - w) / 2, 1 - w)

	return window.window_id, { x, y, w, opts.height }
end

return M
