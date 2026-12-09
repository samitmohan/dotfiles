-- Light/dark switch through the real path: write the mode file, send this nvim
-- SIGUSR1 (what theme-toggle does), check the colorscheme and lualine follow.
-- Run with a scratch state dir so the real mode is never touched:
--   XDG_STATE_HOME=$(mktemp -d) nvim --headless -c "luafile scripts/check_theme.lua"
local state = vim.env.XDG_STATE_HOME
assert(state and state:match("^/[%w/]*/[Tt]mp") or state:match("^/var/folders/"),
  "set XDG_STATE_HOME to a temp dir, or this flips your real theme")
local file = state .. "/theme"
require("lazy").load({ plugins = { "lualine.nvim" } })

local fails = 0
local function check(name, ok)
  print((ok and "ok   " or "FAIL ") .. name)
  if not ok then fails = fails + 1 end
end
local function switch(mode)
  vim.fn.writefile({ mode }, file)
  vim.uv.kill(vim.fn.getpid(), "sigusr1")
  local want = mode == "light" and "solarized8" or "vscode"
  vim.wait(2000, function() return vim.g.colors_name == want end)
end
local function normal_bg() return vim.api.nvim_get_hl(0, { name = "Normal" }).bg end
local function lualine_theme() return require("lualine").get_config().options.theme end

check("no mode file: vscode, dark, no background", vim.g.colors_name == "vscode"
  and vim.o.background == "dark" and normal_bg() == nil and lualine_theme() == "vscode")
switch("light")
check("SIGUSR1 + light: solarized8 light on #fdf6e3", vim.g.colors_name == "solarized8"
  and vim.o.background == "light" and normal_bg() == 0xfdf6e3)
check("light: ecnerwala's low visibility", vim.g.solarized_visibility == "low")
check("light: lualine solarized_light", lualine_theme() == "solarized_light")
switch("dark")
check("SIGUSR1 + dark: back to vscode, no background", vim.g.colors_name == "vscode"
  and vim.o.background == "dark" and normal_bg() == nil)
check("dark: lualine vscode", lualine_theme() == "vscode")
check("class keyword still VSCode blue", vim.api.nvim_get_hl(0, { name = "@keyword", link = false }).fg == 0x569cd6)
vim.cmd(fails == 0 and "qa!" or "cq!")
