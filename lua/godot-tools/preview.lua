local log = require "godot-tools.log"

local M = {}

---@param path string file to preview
---@param opts previewopts?
function M.scene_file(path, opts)
  local scene = require("godot-tools.resource").load_scene(path)
  if not scene then
    log.error "unable to parse scene!"
    return
  end

  local render = require "godot-tools.render"
  local lines, hls = render.scene_tree(scene)
  local max_line_len = vim.iter(lines):fold(0, function(acc, v)
    return math.max(acc, #v)
  end)

  vim.cmd.vsplit()
  local preview_buf = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_buf_set_lines(preview_buf, 0, -1, false, lines)
  for _, hl in ipairs(hls) do
    vim.api.nvim_buf_set_extmark(preview_buf, render.ns_id, hl.line, hl.col_beg, {
      end_col = hl.col_end,
      hl_group = hl.group,
    })
  end
  local preview_title = vim.fs.relpath(vim.fn.getcwd(), path) or path
  vim.api.nvim_buf_set_name(preview_buf, "Preview of " .. preview_title)
  vim.api.nvim_win_set_buf(0, preview_buf)
  vim.api.nvim_win_resize(0, max_line_len + 1, -1, { anchor = "right" })

  vim.bo[preview_buf].modifiable = false
  vim.bo[preview_buf].buftype = "nofile"
  vim.bo[preview_buf].swapfile = false
  vim.bo[preview_buf].bufhidden = "wipe"
  vim.bo[preview_buf].filetype = "gdtools-scene-tree"

  vim.wo[0].number = false
  vim.wo[0].relativenumber = false
  vim.wo[0].signcolumn = "yes"

  local kopts = { buffer = preview_buf, silent = true, nowait = true }
  vim.keymap.set("n", "q", "<cmd>close<CR>", kopts)
end

---@param bufnr? integer buffer to preview, defaults to current
---@param opts {}?
function M.scene_buffer(bufnr, opts)
  bufnr = bufnr or 0
  if not vim.api.nvim_buf_is_valid(bufnr) then
    log.error("invalid buffer: %d", bufnr)
    return
  end

  local buf_name = vim.api.nvim_buf_get_name(bufnr)
  if not require("godot-tools.util").buf_is_ext(bufnr, "tscn") then
    log.error("cannot preview non-tscn buffer: %s", buf_name)
    return
  end

  local path = vim.fs.normalize(vim.fs.abspath(buf_name))
  M.scene_file(path, opts)
end

--- Returns a function that will render `path` into `bufnr`
--- Renders are cached, so repeated calls are quick
---@param opts gdtools.Render.opts?
---@return fun(bufnr: integer, path: string)
function M.buf_scene_previewer(opts)
  local render = require "godot-tools.render"
  local cache = {}
  opts = opts or {}

  return function(bufnr, path)
    path = vim.fs.normalize(path, { _fast = true })
    if not cache[path] then
      local scene = require("godot-tools.resource").load_scene(path)
      if not scene then
        cache[path] = { rendered = { "failed to parse " .. path }, hl_spans = {} }
      else
        local lines, hl_spans = render.scene_tree(scene, opts)
        cache[path] = { rendered = lines, hl_spans = hl_spans }
      end
    end

    local cached = cache[path]
    vim.api.nvim_buf_clear_namespace(bufnr, render.ns_id, 0, -1)
    vim.api.nvim_buf_set_lines(bufnr, 0, -1, false, cached.rendered)
    for _, hl in ipairs(cached.hl_spans) do
      vim.api.nvim_buf_set_extmark(bufnr, render.ns_id, hl.line, hl.col_beg, {
        end_col = hl.col_end,
        hl_group = hl.group,
      })
    end
  end
end

return M
