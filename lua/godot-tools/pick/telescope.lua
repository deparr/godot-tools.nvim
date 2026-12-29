local M = {}


---@param callback fun(path: string)
---@param opts gdtools.Pick.scene_opts
function M.pick_tscn(callback, opts)
  local conf = require("telescope.config").values
  local actions = require "telescope.actions"
  local action_state = require "telescope.actions.state"
  local root = require("godot-tools.project").root
  local ts_opts = vim.tbl_deep_extend("force", { default_text = opts.query, cwd = root }, opts.picker_opts or {})

  local previewer
  if opts.rich_preview then
    local buf_previewer = require("godot-tools.preview").buf_scene_previewer(opts.preview_opts)
    previewer = require("telescope.previewers").new_buffer_previewer({
      title = "Scene Tree",
      define_preview = function(self, entry)
        buf_previewer(self.state.bufnr, entry.path)
      end,
    })
  else
    previewer = conf.file_previewer(ts_opts)
  end

  local find_command = require("godot-tools.pick._find-cmds").tscn()
  require("telescope.pickers").new(ts_opts, {
    prompt_title = "Find Scene",
    finder = require("telescope.finders").new_oneshot_job(
      find_command,
      { entry_maker = require("telescope.make_entry").gen_from_file(ts_opts) }
    ),
    sorter = conf.file_sorter(ts_opts),
    previewer = previewer,
    attach_mappings = function(prompt_bufnr, _map)
      actions.select_default:replace(function()
        local entry = action_state.get_selected_entry()
        actions.close(prompt_bufnr)
        callback(entry.path or entry.value)
      end)
      return true
    end,
  })
  :find()
end

return M
