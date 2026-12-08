-- Self-check for the `# %%` cell parsing in lua/runner.lua.
-- Run: nvim -l ~/.config/nvim/scripts/check_runner.lua
local root = vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":p:h:h")
package.path = root .. "/lua/?.lua;" .. package.path
local cell_bounds = require("runner").cell_bounds

local lines = { "import torch", "# %%", "a = 1", "b = 2", "#%% second", "c = 3", "", "# %%", "d = 4" }
-- { cursor line, want first, want last }
local cases = {
  { 1, 1, 1 }, -- above the first marker: top of file up to it
  { 2, 3, 4 }, -- on a marker: the cell below it
  { 3, 3, 4 },
  { 4, 3, 4 },
  { 6, 6, 7 }, -- `#%%` without the space counts as a marker
  { 9, 9, 9 }, -- last cell runs to end of file
}
for _, c in ipairs(cases) do
  local s, e = cell_bounds(lines, c[1])
  assert(s == c[2] and e == c[3], ("cursor %d: got %d-%d, want %d-%d"):format(c[1], s, e, c[2], c[3]))
end
local s, e = cell_bounds({ "x = 1", "y = 2" }, 2)
assert(s == 1 and e == 2, ("no markers: got %d-%d, want 1-2"):format(s, e))
print(("runner cell_bounds: %d cases ok"):format(#cases + 1))

-- { screen text, ipython waiting for input? }
local is_prompt = require("runner").is_prompt
local screens = {
  { "Installed 16 packages in 108ms\n           In [1]: \n\n\n\n", true }, -- fresh pane, prompt near the top
  { "In [3]: x\nOut[3]: 5\n\nIn [4]: \n", true },
  { "In [2]: exit()\n~/proj ➜ \n", false }, -- quit back to the shell
  { "In [5]: train()\nepoch 1 loss 2.31\n", false }, -- still running
  { "", false },
}
for i, c in ipairs(screens) do
  assert(is_prompt(c[1]) == c[2], ("screen %d: got %s, want %s"):format(i, tostring(not c[2]), tostring(c[2])))
end
print(("runner is_prompt: %d cases ok"):format(#screens))

-- Cmd+Shift+R times the run and nothing before it: not the venv activation or
-- dependency install, not the C compile.
local command = require("runner").command
vim.env.VIRTUAL_ENV = nil
local dir = vim.fn.tempname()
vim.fn.mkdir(dir .. "/.venv/bin", "p")
vim.fn.writefile({}, dir .. "/.venv/bin/python")
local py, c = dir .. "/t.py", dir .. "/t.c"
local function count(s, pat) return select(2, s:gsub(pat, "")) end
local timed_py, plain_py = command("python", py, true), command("python", py, false)
assert(timed_py:match("activate' && time python '" .. vim.pesc(py) .. "'$"), timed_py)
assert(count(timed_py, "time ") == 1, timed_py)
assert(not plain_py:find("time ", 1, true), plain_py)
local timed_c = command("c", c, true)
assert(timed_c:match("^cc .- && time '/tmp/t'$"), timed_c)
assert(command("sh", dir .. "/t.sh", true) == "time bash '" .. dir .. "/t.sh'")
print("runner command: 5 cases ok")

-- A script that declares its deps in a PEP 723 header (`uv add --script f.py
-- <pkg>`) runs through uv on exactly those deps; the timer still skips setup.
local hdr = dir .. "/h.py"
vim.fn.writefile({ "# /// script", '# dependencies = ["einops"]', "# ///", "import einops" }, hdr)
local timed_hdr = command("python", hdr, true)
assert(timed_hdr == ("uv sync -q --script '%s' && time uv run -q --script '%s'"):format(hdr, hdr), timed_hdr)
print("runner script header: 1 case ok")
