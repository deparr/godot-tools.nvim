local M = {}

---@type gdtools.Pick.Backend[]
M.backends = { "telescope", "snacks", "fzf-lua", "mini", "select" }

local modules = {
  telescope = "telescope",
  snacks = "snacks.picker",
  ["fzf-lua"] = "fzf-lua",
  mini = "mini.pick",
  select = true,
}

---@param backend string
---@return boolean
function M.is_available(backend)
  local mod = modules[backend]
  if mod == true then
    return true
  end
  return mod ~= nil and (pcall(require, mod))
end

---@return gdtools.Pick.Backend
local function resolve_auto_backend()
  for _, backend in ipairs(M.backends) do
    if M.is_available(backend) then
      return backend
    end
  end
  return "select"
end

---@type gdtools.Pick.Backend
M.active_backend_name = "auto"
---@type any
active_backend = setmetatable({}, {
  __index = function(_, k)
    if M.active_backend_name == "auto" then
      M.active_backend_name = resolve_auto_backend()
    end
    local mod = require("godot-tools.pick." .. M.active_backend_name)
    active_backend = mod
    return mod[k]
  end,
})

---@class gdtools.Pick.scene_opts?
---@field rich_preview boolean?
---@field force_uid boolean?
---@field preview_opts gdtools.Render.opts?
---@field query string? initial filtering query
---@field backend string? override the global configured backend
---@field picker_opts table? backend specific options
local default_findtscn_opts = {
  rich_preview = false,
  preview_opts = {},
  picker_opts = {},
}

---@param callback fun(ref: gdtools.Resource.Ref, path: string)
---@param opts gdtools.Pick.scene_opts?
function M.scene(callback, opts)
  opts = vim.tbl_deep_extend("keep", opts or {}, default_findtscn_opts)

  -- todo dont like the second closure
  -- but the telescope finder and previewers both make
  -- another closure, its probably fine
  local function transform_ref(path)
    local res = require "godot-tools.resource"
    local ref
    if opts.rich_preview or opts.force_uid then
      local scene = res.load_scene(path)
      ref = scene and scene.uid and { uid = scene.uid } or { path = res.path(path) }
    else
      ref = { path = res.path(path) }
    end
    callback(ref, path)
  end

  if opts.backend and vim.tbl_contains(M.backends, opts.backend) then
    require("godot-tools.pick." .. opts.backend).pick_tscn(transform_ref, opts)
  else
    active_backend.pick_tscn(transform_ref, opts)
  end
end

---@param opts gdtools.Config?
function M.setup(opts)
  local config = require "godot-tools.config"
  opts = opts and vim.tbl_deep_extend("keep", opts, config) or config

  local to_be_loaded = "select"
  if opts.pick.backend == "auto" then
    to_be_loaded = resolve_auto_backend()
  else
    local user_backend = opts.pick.backend
    if not vim.tbl_contains(M.backends, user_backend) or not M.is_available(user_backend) then
      require("godot-tools.log").error("picker backend %s is not available", user_backend)
      return
    end
    to_be_loaded = user_backend
  end
  M.active_backend_name = to_be_loaded
end

function M.health_check()
  local config = require "godot-tools.config"
  local auto_msg = config.pick.backend == "auto" and " (auto resolved)" or ""
  local active_backend = config.pick.backend == "auto" and resolve_auto_backend() or M.active_backend_name
  if M.is_available(M.active_backend_name) then
    vim.health.info(("active backend: %s%s"):format(active_backend, auto_msg))
  else
    -- This should only happen if M.active_backend_name is set raw
    vim.health.warn(("active backend '%s' is not available"):format(active_backend))
  end
  local find_cmds = require "godot-tools.pick._find-cmds"

  if vim.fn.executable "fd" == 1 then
    vim.health.ok "`fd` is executable"
  else
    vim.health.warn "`fd` not found"
  end
  vim.health.info("find tscn command: " .. vim.inspect(find_cmds.tscn()))
end

return M
