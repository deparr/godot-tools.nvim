local M = {}

---@return string[]
function M.tscn()
  if vim.fn.executable "fd" == 0 then
    error "TODO fd alternative"
  end
  local root = require("godot-tools.project").root
  if not root then
    root = vim.fn.getcwd()
  end
  return { "fd", "--base-directory", root, "--type", "f", "--extension", "tscn" }
end

return M
