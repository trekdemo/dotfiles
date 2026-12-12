-- Is a language runtime usable here? executable() is not enough: mise leaves a
-- shim for every installed tool, also when no config in this directory selects
-- a version (a language module left out, or a runtime only a project pins).
-- Such a shim exists but fails, so run it to find out. Results are cached.
local M = {}
local cache = {}

local shims = (vim.env.MISE_DATA_DIR or (vim.env.HOME .. '/.local/share/mise')) .. '/shims/'

---@param cmd string e.g. 'go'
---@param version_args string[] cheap arguments that succeed when cmd works, e.g. { 'version' }
function M.available(cmd, version_args)
  if cache[cmd] == nil then
    local path = vim.fn.exepath(cmd)
    if path == '' then
      cache[cmd] = false
    elseif vim.startswith(path, shims) then
      cache[cmd] = vim.system(vim.list_extend({ cmd }, version_args)):wait().code == 0
    else
      cache[cmd] = true
    end
  end
  return cache[cmd]
end

return M
