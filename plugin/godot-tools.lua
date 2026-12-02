if vim.g.gd_tools_loaded then
  return
end
vim.g.gd_tools_loaded = true

vim.api.nvim_create_user_command("Godot", function(ctx)
  require("godot-tools.cli").run(ctx)
end, {
  nargs = "+",
  bang = true,
  complete = function(lead, line)
    return require("godot-tools.cli").complete(lead, line)
  end,
  desc = "godot-tools.nvim command interface",
})

do
  local function post_startup()
    local config = require "godot-tools.config"
    ---@diagnostic disable-next-line unecessary-if
    if config.editor.auto_connect then
      local project = require "godot-tools.project"
      if project.root then
        require("godot-tools.editor").connect()
      end
    end

    if config.project.auto_watch then
      local project = require "godot-tools.project"
      if project.root then
        require("godot-tools.project").start_watch()
      end
    end
  end

  if vim.v.vim_did_enter == 0 then
    vim.api.nvim_create_autocmd("VimEnter", {
      callback = post_startup,
      once = true,
      desc = "godot-tools.nvim post startup",
    })
  else
    post_startup()
  end
end
