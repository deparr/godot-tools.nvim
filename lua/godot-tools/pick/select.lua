local M = {}

---@param callback fun(path: string)
---@param opts gdtools.Pick.scene_opts
function M.pick_tscn(callback, opts)
  local find_command = require("godot-tools.pick._find-cmds").tscn()
  local res = vim.system(find_command, { text = true }):wait()
  if res.code ~= 0 then
    require("godot-tools.log").error("fd had non 0 exit: %d", res.code)
    if res.stderr then
      require("godot-tools.log").error(res.stderr)
    end
    return
  end
  local items = vim.split(res.stdout or "", "\n", { trimempty = true })

  if opts.query and opts.query ~= "" then
    local query = opts.query
    local filtered = vim
      .iter(items)
      :filter(function(x)
        return x:find(query, 1, true) ~= nil
      end)
      :totable()
    if #filtered > 0 then
      items = filtered
    end
  end

  local sel_opts = vim.tbl_deep_extend("keep", opts.picker_opts or {}, { prompt = "Find Scene:" })
  vim.ui.select(items, sel_opts, function(selection)
    if selection then
      callback(selection)
    end
  end)
end

return M
