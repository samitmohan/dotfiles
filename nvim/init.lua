-- Bootstrap lazy.nvim
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not vim.loop.fs_stat(lazypath) then
  vim.fn.system({
    "git",
    "clone",
    "--filter=blob:none",
    "https://github.com/folke/lazy.nvim.git",
    "--branch=stable",
    lazypath,
  })
end
vim.opt.rtp:prepend(lazypath)

-- No :python3 provider. ftplugin/python probes for pynvim on every .py open:
-- 46 ms of the 111 ms it took to open a python file. No plugin here uses it.
vim.g.loaded_python3_provider = 0

-- Leader key
vim.g.mapleader = " "
vim.g.maplocalleader = " "

-- Basic options
vim.opt.number = true -- absolute only: no relativenumber, no cursorline (Samit's call)
vim.opt.mouse = "a"
vim.opt.showmode = false -- lualine shows the mode
vim.opt.clipboard = "unnamedplus"
vim.opt.swapfile = false
vim.opt.winborder = "rounded" -- borders on K hover, signature help, floats
-- VSCode-style code folding off treesitter: za toggles, zR opens all
vim.opt.foldmethod = "expr"
vim.opt.foldexpr = "v:lua.vim.treesitter.foldexpr()"
vim.opt.foldlevel = 99

-- OSC 52 clipboard for SSH/headless - copies to client terminal clipboard
vim.g.clipboard = {
  name = 'OSC 52',
  copy = {
    ['+'] = require('vim.ui.clipboard.osc52').copy('+'),
    ['*'] = require('vim.ui.clipboard.osc52').copy('*'),
  },
  paste = {
    ['+'] = require('vim.ui.clipboard.osc52').paste('+'),
    ['*'] = require('vim.ui.clipboard.osc52').paste('*'),
  },
}
vim.opt.breakindent = true
vim.opt.undofile = true
vim.opt.ignorecase = true
vim.opt.smartcase = true
vim.opt.signcolumn = "yes"
vim.opt.updatetime = 250
vim.opt.timeoutlen = 300
vim.opt.splitright = true
vim.opt.splitbelow = true
vim.opt.inccommand = "split"
vim.opt.scrolloff = 10
vim.opt.tabstop = 2
vim.opt.shiftwidth = 2
vim.opt.expandtab = true
vim.opt.smartindent = true
vim.opt.termguicolors = true -- colorscheme: vscode.nvim, see lua/plugins/init.lua

-- Load plugins
require("lazy").setup("plugins")

-- Basic keymaps
vim.keymap.set("n", "<Esc>", "<cmd>nohlsearch<CR>")
vim.keymap.set("n", "<leader>q", vim.diagnostic.setqflist, { desc = "Problems (quickfix list)" })
vim.keymap.set("i", "jk", "<Esc>", { desc = "Exit insert mode" })
vim.keymap.set("t", "<Esc><Esc>", "<C-\\><C-n>", { desc = "Exit terminal mode" })

-- Flash the yanked text so you can see what went into the register
vim.api.nvim_create_autocmd("TextYankPost", { callback = function() vim.hl.on_yank() end })

-- VSCode chords. ghostty sends each cmd+key as CSI-u (see ~/.config/ghostty/config)
-- and nvim decodes it as <D-key>. Cmd+B (tree) and Cmd+P (files) live in the
-- plugin specs so they trigger the lazy load.
vim.keymap.set({ "n", "i", "x" }, "<D-s>", "<cmd>update<cr>", { desc = "Save" })
vim.keymap.set("n", "<D-/>", "gcc", { remap = true, desc = "Toggle comment" })
vim.keymap.set("x", "<D-/>", "gc", { remap = true, desc = "Toggle comment" })

-- Cmd+Shift+K: light/dark for cmux and every nvim (lua/theme.lua)
vim.keymap.set({ "n", "i" }, "<D-S-k>", function() vim.system({ "theme-toggle" }) end, { desc = "Toggle light/dark" })
-- nested: lazy.nvim loads solarized8 from a ColorSchemePre autocmd, which would not fire inside this one
vim.api.nvim_create_autocmd("Signal", { pattern = "SIGUSR1", nested = true, callback = function() require("theme").apply() end })

-- Code runner into a cmux pane (lua/runner.lua). Cmd+R runs the file,
-- Cmd+Enter sends the `# %%` cell (or the selection) to ipython.
local runner = function(fn) return function() require("runner")[fn]() end end
vim.keymap.set({ "n", "i" }, "<D-r>", runner("run_file"), { desc = "Run file in cmux pane" })
vim.keymap.set({ "n", "i" }, "<D-S-r>", function() require("runner").run_file({ time = true }) end, { desc = "Run file, timed" })
vim.keymap.set("n", "<D-CR>", runner("send_cell"), { desc = "Run cell in ipython" })
vim.keymap.set("x", "<D-CR>", runner("send_selection"), { desc = "Run selection in ipython" })
vim.keymap.set("n", "<leader>rr", runner("run_file"), { desc = "Run file" })
vim.keymap.set("n", "<leader>rc", runner("send_cell"), { desc = "Run cell" })
vim.keymap.set("x", "<leader>rc", runner("send_selection"), { desc = "Run selection" })
vim.keymap.set("n", "<leader>rp", runner("pick_pane"), { desc = "Pick run pane" })
vim.api.nvim_create_user_command("RunPane", runner("pick_pane"), { desc = "Pick the cmux pane Cmd+R targets" })

-- path:line of the cursor to the clipboard, for pasting into claude
vim.keymap.set("n", "<leader>yf", function()
  vim.fn.setreg("+", vim.fn.expand("%:.") .. ":" .. vim.fn.line("."))
end, { desc = "Copy path:line" })

-- ThePrimeagen's remaps: https://github.com/ThePrimeagen/init.lua/blob/master/lua/theprimeagen/remap.lua

-- Paste over a selection without the selection overwriting the unnamed
-- register, so you can paste the same thing repeatedly. Deletes into the black
-- hole first, then pastes.
vim.keymap.set("x", "<leader>p", [["_dP]], { desc = "Paste over selection, keep register" })

-- Keep the cursor centred while scrolling and while walking search hits.
-- `zv` on n/N also opens any fold the match landed inside.
vim.keymap.set("n", "<C-d>", "<C-d>zz", { desc = "Half page down, centred" })
vim.keymap.set("n", "<C-u>", "<C-u>zz", { desc = "Half page up, centred" })
vim.keymap.set("n", "n", "nzzzv", { desc = "Next search hit, centred" })
vim.keymap.set("n", "N", "Nzzzv", { desc = "Previous search hit, centred" })

-- Move the selected lines and reindent them to their new context.
vim.keymap.set("v", "J", ":m '>+1<CR>gv=gv", { desc = "Move selection down" })
vim.keymap.set("v", "K", ":m '<-2<CR>gv=gv", { desc = "Move selection up" })

-- Join the line below without the cursor jumping to the join point. `mz` drops
-- a mark, `\`z` returns to it.
vim.keymap.set("n", "J", "mzJ`z", { desc = "Join line, keep cursor" })

-- Make the current file executable, for the tools/ scripts.
vim.keymap.set("n", "<leader>x", "<cmd>!chmod +x %<CR>", { silent = true, desc = "chmod +x this file" })

-- Start a substitution of the word under the cursor across the file, with the
-- cursor parked in the replacement slot ready to type.
vim.keymap.set("n", "<leader>s", [[:%s/\<<C-r><C-w>\>/<C-r><C-w>/gI<Left><Left><Left>]],
  { desc = "Substitute word under cursor" })

-- Window navigation between nvim splits (cmux panes have their own keys)
vim.keymap.set("n", "<C-h>", "<C-w><C-h>", { desc = "Move to left window" })
vim.keymap.set("n", "<C-l>", "<C-w><C-l>", { desc = "Move to right window" })
vim.keymap.set("n", "<C-j>", "<C-w><C-j>", { desc = "Move to lower window" })
vim.keymap.set("n", "<C-k>", "<C-w><C-k>", { desc = "Move to upper window" })

-- Claude Code in a cmux split at the current file's directory
local function claude(direction)
  return function()
    local dir = vim.fn.expand("%:p:h")
    if dir == "" then dir = vim.fn.getcwd() end
    require("runner").split(direction, dir, "claude")
  end
end
vim.keymap.set("n", "<leader>cc", claude("right"), { desc = "Claude Code in cmux split" })
vim.keymap.set("n", "<leader>cv", claude("down"), { desc = "Claude Code in cmux split (below)" })
