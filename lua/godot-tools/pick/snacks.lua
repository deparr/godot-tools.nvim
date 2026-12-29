local M = {}

---@param callback fun(path: string)
---@param opts gdtools.Pick.scene_opts
function M.pick_tscn(callback, opts)
  local root = require("godot-tools.project").root or vim.fn.getcwd()
  local args = require("godot-tools.pick._find-cmds").tscn()
  local cmd = table.remove(args, 1)
  local preview = "file"
  if opts.rich_preview then
    local buf_previewer = require("godot-tools.preview").buf_scene_previewer(opts.preview_opts)
    preview = function(ctx)
      ctx.preview:reset()
      ctx.preview:set_title "Scene Tree"

      vim.wo[ctx.win].number = false
      local buf = ctx.buf
      vim.bo[buf].modifiable = true
      buf_previewer(buf, ctx.item.file)
      vim.bo[buf].modifiable = false
    end
  end

  local pick_opts = vim.tbl_deep_extend("force", {
    title = "Find Scene",
    format = "file",
    pattern = opts.query,
    preview = preview,
    confirm = function(picker, item)
      picker:close()
      if item then
        vim.schedule(function()
          callback(item.file)
        end)
      end
    end,
    finder = function(_opts, ctx)
      return require("snacks.picker.source.proc").proc(ctx:opts({
        cmd = cmd,
        args = args,
        transform = function(item)
          item.cwd = root -- not sure if i need this
          item.file = item.text
        end,
      }), ctx)
    end,
  }, opts.picker_opts or {})
  require("snacks.picker").pick(pick_opts)
end

return M
