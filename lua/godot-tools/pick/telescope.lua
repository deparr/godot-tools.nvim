local M = {}

---@param opts gdtools.Render.opts?
---@return Previewer telescope previwer object
function M.tscn_previewer(opts)
  local render = require "godot-tools.render"
  local previewers = require "telescope.previewers"
  local cache = {}
  opts = opts or {}

  return previewers.new_buffer_previewer({
    title = "Scene Tree",
    define_preview = function(self, entry, _status)
      local path = vim.fs.normalize(entry.path, { _fast = true })
      if not cache[path] then
        local resource = require "godot-tools.resource"
        local scene = resource.load_scene(path)
        if not scene then
          vim.api.nvim_buf_set_lines(self.state.bufnr, 0, -1, false, "Error parsing scene")
          return
        end
        local lines, hl_spans = render.scene_tree(scene, opts.render)
        cache[path] = { rendered = lines, hl_spans = hl_spans }
      end

      local cached = cache[path]
      local rendered, hl_spans = cached.rendered, cached.hl_spans
      vim.api.nvim_buf_set_lines(self.state.bufnr, 0, -1, false, rendered)
      for _, hl in ipairs(hl_spans) do
        vim.api.nvim_buf_set_extmark(self.state.bufnr, render.ns_id, hl.line, hl.col_beg, {
          end_col = hl.col_end,
          hl_group = hl.group,
        })
      end
    end,
  })
end

---@param callback fun(path: string)
---@param opts gdtools.Pick.scene_opts
function M.pick_tscn(callback, opts)
  local conf = require("telescope.config").values
  local actions = require "telescope.actions"
  local action_state = require "telescope.actions.state"
  local root = require("godot-tools.project").root
  local ts_opts = vim.tbl_extend("force", { default_text = opts.query, cwd = root }, opts.picker_opts or {})

  local find_command = require("godot-tools.pick._find-cmds").tscn()

  require("telescope.pickers").new(ts_opts, {
    prompt_title = "Find Scene",
    finder = require("telescope.finders").new_oneshot_job(
      find_command,
      { entry_maker = require("telescope.make_entry").gen_from_file(ts_opts) }
    ),
    sorter = conf.file_sorter(ts_opts),
    previewer = opts.rich_preview and M.tscn_previewer(opts.preview_opts) or conf.file_previewer(ts_opts),
    attach_mappings = function(prompt_bufnr, _map)
      actions.select_default:replace(function()
        local entry = action_state.get_selected_entry()
        actions.close(prompt_bufnr)
        callback(entry.path)
      end)
      return true
    end,
  })
  :find()
end

return M
