local M = {}

---@param cmd_line string
---@return string cmd_name, string[] args
local function parse(cmd_line)
  -- HACK: replace escaped spaces with "\\x20" and then add them back
  -- as regular spaces to support escaped spaces
  local split = vim.split(vim.trim(cmd_line):gsub("%\\ ", "\\x20"), "%s+")
  split = vim
    .iter(split)
    :map(function(x)
      return (x:gsub("\\x20", " "))
    end)
    :totable()
  if vim.startswith(cmd_line, "Godot") then
    table.remove(split, 1)
  end
  -- for completions
  if cmd_line:sub(-1) == " " then
    split[#split + 1] = ""
  end
  return table.remove(split, 1) or "", split
end

---@param lead string
---@return string[]
local function scene_complete(lead)
  ---@diagnostic disable-next-line call-non-callable
  return vim
    .iter(vim.fn.getcompletion(lead, "file"))
    :filter(function(x)
      return x:match ".%/$" or x:match "%.tscn$"
    end)
    :totable()
end

local function list_complete(lead, list)
  return vim
    .iter(list)
    :filter(function(x)
      return vim.startswith(x, lead)
    end)
    :totable()
end

---@type table<string, gdtools.Command>
local commands = {
  connect = {
    fn = function(ctx)
      require("godot-tools.editor").connect(ctx.args[1])
    end,
    nargs = 0,
  },
  open = {
    fn = function(ctx)
      local path, line, col = ctx.args[1], ctx.args[2], ctx.args[3]
      require("godot-tools.editor").open(path, line, col)
    end,
    nargs = 1,
  },
  main = {
    fn = function(_ctx)
      require("godot-tools.run").main()
    end,
    nargs = 0,
  },
  run = {
    fn = function(ctx)
      local arg = ctx.args[1]
      if arg and (vim.fs.ext(arg) == "tscn" or vim.startswith(arg, "uid://")) then
        local ref = vim.startswith(arg, "uid://") and { uid = arg }
          or { path = require("godot-tools.resource").path(arg) }
        require("godot-tools.run").scene(ref)
        return
      end

      if not arg and require("godot-tools.util").buf_is_ext(0, "tscn") then
        local bufname = vim.api.nvim_buf_get_name(0)
        local path = require("godot-tools.resource").path(bufname)
        require("godot-tools.run").scene({ path = path })
        return
      end

      require("godot-tools.pick").scene(require("godot-tools.run").scene, { query = arg, rich_preview = true })
    end,
    nargs = 0,
    complete = function(args)
      return scene_complete(args[#args])
    end,
  },
  rerun = {
    fn = function(_ctx)
      require("godot-tools.run").last()
    end,
    nargs = 0,
  },
  preview = {
    fn = function(ctx)
      local path = ctx.args[1]
      if path and vim.fs.ext(path) == "tscn" then
        local bufnr = vim.fn.bufadd(vim.fs.normalize(path))
        vim.api.nvim_win_set_buf(0, bufnr)
        require("godot-tools.preview").scene_file(path)
        return
      end

      if not path and require("godot-tools.util").buf_is_ext(0, "tscn") then
        require("godot-tools.preview").scene_buffer()
        return
      end

      require("godot-tools.pick").scene(function(_, selection)
        local bufnr = vim.fn.bufadd(vim.fs.normalize(selection))
        vim.api.nvim_win_set_buf(0, bufnr)
        require("godot-tools.preview").scene_file(selection)
      end, { query = path })
    end,
    nargs = 0,
    complete = function(args)
      return scene_complete(args[#args])
    end,
  },
  editor = {
    fn = function(_ctx)
      require("godot-tools.run").editor()
    end,
    nargs = 0,
  },
  export = {
    fn = function(ctx)
      local preset = ctx.args[1]
      if preset then
        local mode, path = ctx.args[2], ctx.args[3]
        require("godot-tools.run").export_runnable(preset, { mode = mode, path_override = path })
        return
      end
      local presets = require("godot-tools.project").runnable_preset_names()
      if not presets or #presets == 0 then
        require("godot-tools.log").error "unable to find any export presets"
        return
      end
      vim.ui.select(presets, { prompt = "Export a Preset:" }, function(choice)
        if choice then
          require("godot-tools.run").export_runnable(choice)
        end
      end)
    end,
    nargs = 0,
    complete = function(args)
      local candidates
      if #args == 1 then
        local names = require("godot-tools.project").runnable_preset_names() or {}
        candidates = list_complete(args[1], names)
        candidates = vim
          .iter(candidates)
          :map(function(x)
            return vim.fn.escape(x, " ")
          end)
          :totable()
      elseif #args == 2 then
        candidates = list_complete(args[2], { "debug", "release" })
      elseif #args == 3 then
        candidates = vim.fn.getcompletion(args[3], "dir")
      end
      return candidates
    end,
  },
  status = {
    fn = function(_ctx)
      vim.cmd.checkhealth "godot-tools"
    end,
    nargs = 0,
  },
}

---@param arglead string
---@param line string full cmdline
---@return string[] # completion candidates
function M.complete(arglead, line)
  local cmd, args = parse(line)
  if #args > 0 then
    local cmd_info = commands[cmd]
    if not cmd_info or not cmd_info.complete then
      return {}
    end
    return type(cmd_info.complete) == "function" and cmd_info.complete(args) or cmd_info.complete
  end

  local command_names = vim.tbl_keys(commands)
  table.sort(command_names)
  return list_complete(cmd, command_names)
end

---@param ctx vim.api.keyset.create_user_command.command_args
function M.run(ctx)
  local cmd_name, args = parse(ctx.args)
  local log = require "godot-tools.log"
  local cmd = commands[cmd_name]
  if cmd == nil then
    log.error("command '%s' does not exist", cmd_name)
    return
  end
  if #args < cmd.nargs then
    log.error("'%s': expected at least %d args, got %d", cmd_name, cmd.nargs, #args)
    return
  end

  cmd.fn({ cmd = cmd_name, args = args })
end

return M
