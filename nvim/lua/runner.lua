-- Code runner for cmux panes (VSCode Code Runner, "run in terminal" style).
--
-- Cmd+R runs the current file, Cmd+Enter sends the `# %%` cell under the
-- cursor (or a visual selection) to ipython. Both target one "run pane": a cmux
-- split made on first use and reused after. :RunPane points it at a pane you
-- already have open instead.
--
-- Python runs inside a venv, activated in the pane: the one python_env() picks,
-- created first if there is none. A script with a PEP 723 header (deps
-- declared in the file by `uv add --script f.py <pkg>`) runs through uv on
-- exactly those deps instead. Nothing gets installed that the file or its
-- project did not declare.
--
-- Cells go over as one line, exec(compile(...)) of a temp file padded with
-- blank lines, so ipython never sees multi-line input (no autoindent mangling)
-- and tracebacks name the real file and line.

local M = {}

local pane -- cmux surface ref of the run pane, e.g. "surface:21"
local q = vim.fn.shellescape

local function cmux(args)
  local r = vim.system(vim.list_extend({ "cmux" }, args), { text = true }):wait()
  return r.code == 0, (r.stdout or "") .. (r.stderr or "")
end

-- cmux turns the two characters `\n` into Enter.
local function send(text)
  return cmux({ "send", "--surface", pane, text .. "\\n" })
end

local function ensure_pane()
  if pane and cmux({ "read-screen", "--surface", pane, "--lines", "1" }) then return true end
  local ok, out = cmux({ "new-split", "right" })
  pane = ok and out:match("surface:%d+") or nil
  if not pane then
    vim.notify("cmux new-split failed: " .. out, vim.log.levels.ERROR)
    return false
  end
  return true
end

-- ipython is waiting for input when the last non-blank line on the pane is
-- its prompt. A fresh pane draws that prompt near the top, so reading only the
-- bottom few lines misses it.
-- shortcut: a cell still running reads as "no REPL" (its output is the last
-- line), so a send then types into the busy ipython; track a busy flag if it bites.
function M.is_prompt(screen)
  local last = ""
  for line in screen:gmatch("[^\n]+") do
    if line:match("%S") then last = line end
  end
  return last:match("In %[%d+%]:%s*$") ~= nil
end

local function in_repl()
  local ok, out = cmux({ "read-screen", "--surface", pane })
  return ok and M.is_prompt(out)
end

-- Call fn once ipython shows its prompt. Polls instead of blocking: the first
-- start may be creating a venv and installing torch.
local function when_repl(fn, tries)
  tries = tries or 600 -- 500 ms apart, 5 minutes
  if in_repl() then return fn() end
  if tries == 0 then
    vim.notify("ipython did not start in " .. pane, vim.log.levels.ERROR)
    return
  end
  vim.defer_fn(function() when_repl(fn, tries - 1) end, 500)
end

local function cd(dir)
  return "cd " .. q(dir) .. " && "
end

-- The venv a python file in `dir` runs in, plus the shell step that creates it
-- (nil when it already exists).
-- 1. A venv that was active when nvim started.
-- 2. The nearest .venv or venv walking up from the file. A pyproject.toml marks
--    a project boundary: a project without its own .venv gets one from
--    `uv sync` (with its declared deps) instead of borrowing one from above.
-- 3. Nothing found: a new .venv next to the file, on 3.12. uv's default here is
--    free-threaded 3.14t, which plenty of ML packages ship no wheels for.
function M.python_env(dir)
  local active = vim.env.VIRTUAL_ENV
  if active and vim.uv.fs_stat(active .. "/bin/python") then return active end
  local d = dir
  while true do
    for _, name in ipairs({ ".venv", "venv" }) do
      if vim.uv.fs_stat(d .. "/" .. name .. "/bin/python") then return d .. "/" .. name end
    end
    if vim.uv.fs_stat(d .. "/pyproject.toml") then
      return d .. "/.venv", "uv sync --project " .. q(d)
    end
    local up = vim.fs.dirname(d)
    if up == d then break end
    d = up
  end
  return dir .. "/.venv", "uv venv --python 3.12 " .. q(dir .. "/.venv")
end

-- Shell steps that leave the pane inside the file's venv: create it if
-- needed, then activate it.
local function python_env_steps(file)
  local venv, create = M.python_env(vim.fs.dirname(file))
  local steps = create and { create } or {}
  steps[#steps + 1] = "source " .. q(venv .. "/bin/activate")
  return table.concat(steps, " && ")
end

-- Per filetype: the steps before the run (venv, compile; nil when
-- there are none) and the run itself. Split so the timer covers only the run.
-- shortcut: only looks for the header in the first 40 lines, where
-- `uv add --script` writes it; read the whole file if one ever sits lower.
local function has_script_header(file)
  return vim.fn.filereadable(file) == 1 and vim.tbl_contains(vim.fn.readfile(file, "", 40), "# /// script")
end

local commands = {
  python = function(f)
    if has_script_header(f) then return "uv sync -q --script " .. q(f), "uv run -q --script " .. q(f) end
    return python_env_steps(f), "python " .. q(f)
  end,
  c = function(f)
    local out = q("/tmp/" .. vim.fn.fnamemodify(f, ":t:r"))
    return ("cc -g -O2 -Wall -o %s %s"):format(out, q(f)), out
  end,
  cpp = function(f)
    local out = q("/tmp/" .. vim.fn.fnamemodify(f, ":t:r"))
    return ("c++ -std=c++17 -g -O2 -Wall -o %s %s"):format(out, q(f)), out
  end,
  sh = function(f) return nil, "bash " .. q(f) end,
  rust = function() return "cargo build --release", "cargo run --release" end,
}

-- Shell command that runs `file`, with the shell's `time` on the run alone
-- when `timed`. nil for a filetype with no runner.
function M.command(ft, file, timed)
  local make = commands[ft]
  if not make then return nil end
  local prep, run = make(file)
  if timed then run = "time " .. run end
  return prep and (prep .. " && " .. run) or run
end

-- opts.time: print wall time after the run (Cmd+Shift+R)
function M.run_file(opts)
  local timed = opts and opts.time
  local ft = vim.bo.filetype
  local file = vim.fn.expand("%:p")
  local cmd = M.command(ft, file, timed)
  if not cmd then
    vim.notify("no runner for filetype " .. ft, vim.log.levels.WARN)
    return
  end
  vim.cmd("silent update")
  if not ensure_pane() then return end
  if not in_repl() then
    send(cd(vim.fs.dirname(file)) .. cmd)
  elseif ft == "python" then
    -- ipython is up in the pane: %run keeps you in it (-t prints the timing)
    send("%run " .. (timed and "-t " or "") .. q(file))
  else
    send("!" .. cmd)
  end
end

-- First and last line of the `# %%` cell around `cur` (1-based, inclusive).
-- A marker line belongs to the cell below it. No markers: the whole file.
function M.cell_bounds(lines, cur)
  local marker = "^#%s*%%%%"
  local s, e = 1, #lines
  for l = cur, 1, -1 do
    if lines[l]:match(marker) then s = l + 1; break end
  end
  for l = cur + 1, #lines do
    if lines[l]:match(marker) then e = l - 1; break end
  end
  return s, e
end

local function send_lines(s, e)
  if not ensure_pane() then return end
  local src = vim.fn.expand("%:p")
  local padded = {}
  for _ = 1, s - 1 do padded[#padded + 1] = "" end
  vim.list_extend(padded, vim.api.nvim_buf_get_lines(0, s - 1, e, false))
  local tmp = vim.fn.tempname() .. ".py"
  vim.fn.writefile(padded, tmp)
  local line = ("exec(compile(open(%s).read(), %s, 'exec'))"):format(vim.json.encode(tmp), vim.json.encode(src))
  if in_repl() then return send(line) end
  -- ipython on the script's declared deps, or on top of the file's venv;
  -- `--with` keeps ipython itself out of both.
  local start = has_script_header(src) and ("uv run --with-requirements " .. q(src))
    or (python_env_steps(src) .. " && uv run")
  send(cd(vim.fs.dirname(src)) .. start .. " --with ipython ipython --no-banner")
  when_repl(function() send(line) end)
end

function M.send_cell()
  local lines = vim.api.nvim_buf_get_lines(0, 0, -1, false)
  local s, e = M.cell_bounds(lines, vim.fn.line("."))
  send_lines(s, e)
  -- like VSCode's Shift+Enter: land in the next cell
  vim.api.nvim_win_set_cursor(0, { math.min(e + 2, #lines), 0 })
end

function M.send_selection()
  local a, b = vim.fn.line("v"), vim.fn.line(".")
  vim.api.nvim_feedkeys(vim.keycode("<Esc>"), "nx", false)
  send_lines(math.min(a, b), math.max(a, b))
end

-- Point the runner at an existing pane instead of making a split.
function M.pick_pane()
  local _, panes = cmux({ "list-panes" })
  local items = {}
  for p in panes:gmatch("pane:%d+") do
    local _, surfaces = cmux({ "list-pane-surfaces", "--pane", p })
    for line in surfaces:gmatch("[^\n]+") do
      local ref = line:match("surface:%d+")
      if ref then items[#items + 1] = { ref = ref, label = p .. "  " .. vim.trim(line:gsub("^%*", "")) } end
    end
  end
  vim.ui.select(items, { prompt = "Run pane", format_item = function(i) return i.label end }, function(choice)
    if choice then pane = choice.ref end
  end)
end

-- New cmux split in `dir` running `cmd` (used for the claude splits).
function M.split(direction, dir, cmd)
  local ok, out = cmux({ "new-split", direction })
  local ref = ok and out:match("surface:%d+")
  if not ref then
    vim.notify("cmux new-split failed: " .. out, vim.log.levels.ERROR)
    return
  end
  cmux({ "send", "--surface", ref, cd(dir) .. cmd .. "\\n" })
end

return M
