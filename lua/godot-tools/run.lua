local M = {}

local config = require "godot-tools.config"
local log = require "godot-tools.log"
local util = require "godot-tools.util"

local api = vim.api

---@class gdtools.Run.State
M.state = {
  ---@type gdtools.Resource.Ref
  last_scene = nil,
  ---@type integer
  console_buf = -1,
  ---@type integer
  console_win = -1,
  ---@type table<number, { argv: string[], pid: integer, id: integer }>
  jobs = {},
}

--- Run the project's main scene
function M.main()
  M.scene(require("godot-tools.project").main_scene)
end

--- Run the last scene run with M.scene
---@param ref? gdtools.Resource.Ref
function M.last(ref)
  if not M.state.last_scene then
    if not ref then
      log.error "no last scene to run!"
      return
    end
    M.state.last_scene = ref
  end
  M.scene(M.state.last_scene)
end

--- Run a specific scene
---@param ref gdtools.Resource.Ref
function M.scene(ref)
  if not ref then
    log.error "need a scene to run!"
    return
  end

  local scene_id = ref.uid or ref.path
  if not scene_id then
    log.error "ref has no data"
    return
  end

  local project = require "godot-tools.project"
  if not project.root then
    log.error "project root is missing. not running scene"
    return
  end

  -- clean up our old buffer and win
  -- todo this should use nvim_api instead of the interactive commands
  if api.nvim_buf_is_valid(M.state.console_buf) then
    api.nvim_buf_delete(M.state.console_buf, { force = true })
  end
  M.state.console_buf = api.nvim_create_buf(true, false)

  if not api.nvim_win_is_valid(M.state.console_win) then
    vim.cmd "bot split"
    M.state.console_win = api.nvim_get_current_win()
    api.nvim_win_resize(M.state.console_win, -1, 20, { anchor = "bottom" })
  else
    api.nvim_set_current_win(M.state.console_win)
  end
  api.nvim_win_set_buf(M.state.console_win, M.state.console_buf)

  vim.bo.filetype = "gdtools-console"
  api.nvim_set_option_value("scrolloff", 999, { win = M.state.console_win, scope = "local" })

  local argv = { config.run.bin_console, "--path", project.root, "--scene", scene_id }
  local id
  id = vim.fn.jobstart(argv, {
    term = true,
    on_exit = function()
      M.state.jobs[id] = nil
    end,
  })

  if id > 0 then
    vim.cmd "startinsert"
    M.state.jobs[id] = { argv = argv, pid = vim.fn.jobpid(id), id = id }
    M.state.last_scene = ref
  else
    log.error("unable to run godot: " .. (id == -1 and "invaild job args" or "cmd[0] is not executable"))
  end
end

--- Opens opens the project at
--- `require("godot-tools.project").root` in the godot editor
---
--- TODO ~~starting the editor with the _console bin keeps a separate process around
--- for the console, not the biggest deal but kinda annoying~~
--- So actually, detach doesn't properly detach from non _console bins. Powershell hangs on
--- exit if the non _console bin is still running. Need to further test this on pwsh and linux
function M.editor()
  local project = require "godot-tools.project"
  if not project.root then
    log.error "project root is missing, not opening editor"
    return
  end
  local args = { config.run.bin_console, "--editor", "--path", project.root }
  vim.system(args, {
    detach = true,
    cwd = project.root,
    stderr = false,
    stdout = false,
  })
end

--- toggles visibility of the godot console buffer
function M.toggle_console()
  if not api.nvim_buf_is_valid(M.state.console_buf) then
    log.warn("bufnr %d is invalid", M.state.console_buf)
    return
  end

  if api.nvim_win_is_valid(M.state.console_win) then
    api.nvim_win_close(M.state.console_win, false)
  else
    vim.cmd "bot split"
    M.state.console_win = api.nvim_get_current_win()
    api.nvim_win_resize(M.state.console_win, -1, 20, { anchor = "bottom" })
    api.nvim_win_set_buf(M.state.console_win, M.state.console_buf)
  end
end

local function strip_ansi(s)
  return (s:gsub("\27%[[%d;:]*[A-Za-z]", ""))
end

---@class gdtools.ExportOpts
---@field mode "debug"|"release"
---@field path_override string?

---@param preset string
---@param opts gdtools.ExportOpts?
function M.export_runnable(preset, opts)
  if type(preset) ~= "string" then
    log.error "run.export_preset: preset must be a string!"
    return
  end
  opts = opts or { mode = "debug" }
  if not opts.mode then
    opts.mode = "debug"
  end

  local proj_path = require("godot-tools.project").root or vim.fn.getcwd()
  local mode_arg = opts.mode == "release" and "--export-release" or "--export-debug"
  local path_arg = opts.path_override and vim.fs.normalize(vim.fs.abspath(opts.path_override)) or nil
  local argv = { config.run.bin, "--path", proj_path, "--no-header", "--headless", mode_arg, preset, path_arg }

  -- todo exports can be kinda long lived, this should probably be a tracked job
  vim.system(argv, { text = true }, function(stat)
    if stat.code ~= 0 then
      local cleaned_error = vim.split(strip_ansi(stat.stderr), "\n")
      local title = ("Export Result for %s"):format(preset)
      util.open_float(cleaned_error, { title = title, close_on_focus_loss = true })
    else
      log.info("Exported '%s' successfully", preset)
    end
  end)
  log.info("Starting export '%s'", preset)
end

function M.health_check()
  if vim.fn.executable(config.run.bin) == 0 then
    vim.health.warn(("`%s` is not executable."):format(config.run.bin))
  else
    vim.health.ok(("`%s` is executable"):format(config.run.bin))
  end

  if config.run.bin_console ~= config.run.bin then
    if vim.fn.executable(config.run.bin_console) == 0 then
      vim.health.warn(("`%s` is not executable."):format(config.run.bin_console))
    else
      vim.health.ok(("`%s` is executable"):format(config.run.bin_console))
    end
  end

  local num_jobs = #vim.tbl_keys(M.state.jobs)
  if num_jobs > 0 then
    local lines = { ("Active Jobs (%d): "):format(num_jobs) }
    local n = 1
    for _, job in pairs(M.state.jobs) do
      lines[n + 1] = ("  ID=%d PID=%d argv='%s'"):format(job.id, job.pid, table.concat(job.argv, " "))
      n = n + 1
    end
    vim.health.info(table.concat(lines, "\n"))
  else
    vim.health.info "No active jobs"
  end
end

return M
