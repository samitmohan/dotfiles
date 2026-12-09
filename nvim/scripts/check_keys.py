"""Feed nvim the bytes ghostty sends for each Cmd chord and check it lands.

ghostty turns cmd+<key> into CSI-u (`keybind = super+r=csi:114;9u` in
~/.config/ghostty/config) and nvim decodes that as <D-r>. This runs the real
config in a pty, writes those exact bytes, and checks the effect of each
mapping. The runner module is stubbed so Cmd+R / Cmd+Enter only record a hit
instead of opening cmux splits.

The file has an unformatted line on purpose: saving must leave it alone,
because format-on-save is off by choice (manual format is <leader>cf).

Run: uv run --no-project python ~/.config/nvim/scripts/check_keys.py
"""

import fcntl
import json
import os
import pty
import select
import struct
import sys
import tempfile
import termios
import time

tmp = tempfile.mkdtemp()
src = os.path.join(tmp, "k.py")
log = os.path.join(tmp, "result.json")
with open(src, "w") as f:
    f.write("x = 1\ny  =  2\n")
# Cmd+Shift+K runs `theme-toggle` off PATH; this fake one only leaves a mark,
# so the check never flips the real cmux theme
fake = os.path.join(tmp, "theme-toggle")
with open(fake, "w") as f:
    f.write(f"#!/bin/sh\ntouch {tmp}/toggled\n")
os.chmod(fake, 0o755)

stub = (
    "lua _G.HITS = {}; package.loaded.runner = setmetatable({}, "
    "{ __index = function(_, k) return function(o) "
    "table.insert(HITS, k .. ((type(o) == 'table' and o.time) and ':time' or '')) end end })"
)
dump = (
    "lua vim.defer_fn(function() vim.fn.writefile({ vim.json.encode({ hits = HITS, "
    f"line1 = vim.fn.getbufline(vim.fn.bufnr('{src}'), 1)[1], "
    "fts = vim.tbl_map(function(w) return vim.bo[vim.api.nvim_win_get_buf(w)].filetype end, "
    f"vim.api.nvim_list_wins()) }}) }}, '{log}'); vim.cmd('qa!') end, 7000)"
)

pid, fd = pty.fork()
if pid == 0:
    os.chdir(tmp)  # neo-tree asks to change cwd for files outside it
    os.environ["PATH"] = tmp + ":" + os.environ["PATH"]
    os.execvp("nvim", ["nvim", src, "-c", stub, "-c", dump])
fcntl.ioctl(fd, termios.TIOCSWINSZ, struct.pack("HHHH", 40, 140, 0, 0))


def drain(seconds):
    end = time.time() + seconds
    while time.time() < end:
        r, _, _ = select.select([fd], [], [], 0.05)
        if r:
            try:
                os.read(fd, 65536)
            except OSError:
                return


drain(3)  # startup, lazy.nvim, LSP attach
chords = [
    ("<D-/> comment", b"\x1b[47;9u"),
    ("<D-s> save", b"\x1b[115;9u"),
    ("<D-r> run file", b"\x1b[114;9u"),
    ("<D-S-r> timed run", b"\x1b[114;10u"),
    ("<D-CR> run cell", b"\x1b[13;9u"),
    ("<D-b> file tree", b"\x1b[98;9u"),
    ("<D-S-k> light/dark", b"\x1b[107;10u"),
]
for _, seq in chords:
    os.write(fd, seq)
    drain(0.6)
drain(6)
os.waitpid(pid, 0)

with open(log) as f:
    res = json.load(f)
with open(src) as f:
    on_disk = f.read()
checks = {
    "<D-/> comment": res["line1"] == "# x = 1",
    "<D-s> save, no format": on_disk == "# x = 1\ny  =  2\n",
    "<D-r> run file": "run_file" in res["hits"],
    "<D-S-r> timed run": "run_file:time" in res["hits"],
    "<D-CR> run cell": "send_cell" in res["hits"],
    "<D-b> file tree": "neo-tree" in res["fts"],
    "<D-S-k> runs theme-toggle": os.path.exists(os.path.join(tmp, "toggled")),
}
for name, ok in checks.items():
    print(f"{'ok  ' if ok else 'FAIL'} {name}")
if not all(checks.values()):
    print("state:", res, "file:", repr(on_disk))
    sys.exit(1)
