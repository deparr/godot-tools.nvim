local M = {}

---@param callback fun(path: string)
---@param opts gdtools.Pick.scene_opts
function M.pick_tscn(callback, opts)
  local mini = require "mini.pick"
  local preview
  if opts.rich_preview then
    local buf_previewer = require("godot-tools.preview").buf_scene_previewer(opts.preview_opts)
    preview = function(bufnr, item)
      buf_previewer(bufnr, item)
    end
  end

  local picker_opts = vim.tbl_deep_extend("keep", opts.picker_opts or {}, {
    name = "Find Scene",
    preview = preview,
    choose = function(item)
      if item then
        vim.schedule(function()
          callback(item)
        end)
      end
    end
  })
  local find_cmd = require("godot-tools.pick._find-cmds").tscn()
  mini.builtin.cli({ command = find_cmd }, { source = picker_opts })
end

return M
