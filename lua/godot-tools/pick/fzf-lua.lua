local M = {}

---@param render_opts gdtools.Render.opts
local function tscn_previewer(render_opts)
  local builtin = require("fzf-lua.previewer.builtin")
  local buf_previewer = require("godot-tools.preview").buf_scene_previewer(render_opts)

  local Previewer = builtin.base:extend()

  function Previewer:new(o, opts, fzf_win)
    Previewer.super.new(self, o, opts, fzf_win)
    setmetatable(self, Previewer)
    return self
  end

  function Previewer:populate_preview_buf(entry_str)
    local bufnr = self:get_tmp_buffer()
    buf_previewer(bufnr, entry_str)
    self:set_preview_buf(bufnr)
    self.win:update_preview_title((" %s "):format(entry_str))
    self.win:update_preview_scrollbar()
  end

  function Previewer:gen_winopts()
    local winopts = {
      number = false,
      cursorline = false,
    }
    return vim.tbl_extend("force", self.winopts, winopts)
  end

  return Previewer
end

---@param callback fun(path: string)
---@param opts gdtools.Pick.scene_opts
function M.pick_tscn(callback, opts)
  local fzf = require "fzf-lua"
  local find_cmd_tbl = require("godot-tools.pick._find-cmds").tscn()
  local find_cmd = table.concat(find_cmd_tbl, " ")
  local picker_opts = vim.tbl_deep_extend("keep", opts.picker_opts or {}, {
    prompt = "Scene>",
    query = opts.query,
    previewer = opts.rich_preview and tscn_previewer(opts.preview_opts) or "builtin",
    actions = {
      default = function(selected)
        if selected and selected[1] then
          callback(selected[1])
        end
      end,
    },
  })
  fzf.fzf_exec(find_cmd, picker_opts)
end

return M
