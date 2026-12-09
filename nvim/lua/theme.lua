-- Light/dark. Cmd+Shift+K runs theme-toggle (samitmohan-dotfiles/bin), which
-- writes the mode to ~/.local/state/theme, sets the cmux theme to match and
-- sends every nvim SIGUSR1; each one re-reads the file here.
-- dark: geohot's look, vscode Dark Modern on the terminal's black.
-- light: ecnerwala's, solarized8 light with low visibility (his init.lua).
local M = {}
local file = (vim.env.XDG_STATE_HOME or vim.fn.expand("~/.local/state")) .. "/theme"

function M.mode()
  local f = io.open(file)
  if not f then return "dark" end
  local mode = f:read("l")
  f:close()
  return mode == "light" and "light" or "dark"
end

function M.lualine()
  return M.mode() == "light" and "solarized_light" or "vscode"
end

function M.apply()
  if M.mode() == "light" then
    vim.g.solarized_visibility = "low"
    vim.o.background = "light"
    vim.cmd.colorscheme("solarized8")
  else
    vim.cmd.colorscheme("vscode")
  end
  if package.loaded.lualine then
    local config = require("lualine").get_config()
    config.options.theme = M.lualine()
    require("lualine").setup(config)
  end
end

return M
