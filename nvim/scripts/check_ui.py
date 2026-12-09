"""Render the real config in a pty and check the look Samit asked for.

- nothing drawn over indentation (no indent guides, no scope line)
- absolute line numbers (no relativenumber), no cursorline
- no background on the editor or the statusline bar: the terminal's black shows through
- ruff reports only code that will break (syntax errors, undefined names):
  no style suggestions like E731 "do not assign a lambda" or E701 one-liners,
  while the planted undefined name (F821) must show up, so the check is not vacuous
- no highlight on other uses of the word under the cursor
- colorscheme is vscode (VSCode Dark Modern colors, geohot's editor), never
  tokyonight: `class` renders in VSCode's keyword blue #569cd6
- gitsigns "added" bars are green
- ruff formats to 150-character lines (tinygrad's limit), not its default 88
- ghostty runs geohot's boring theme, pure black background

pyte stands in for the terminal and keeps every cell's glyph and colors.

Run: uv run --no-project --with pyte python ~/.config/nvim/scripts/check_ui.py
"""

import fcntl
import json
import os
import pty
import re
import select
import struct
import sys
import tempfile
import termios
import time

import pyte

COLS, ROWS = 120, 30
tmp = tempfile.mkdtemp()
src = os.path.join(tmp, "u.py")
log = os.path.join(tmp, "state.json")
with open(src, "w") as f:
    f.write(
        "class Value:\n"
        "    def __init__(self, data):\n"
        "        self.data = data\n"
        "        if data: x = 1; y = 2\n"
        "\n"
        "    def f(self):\n"
        "        g = lambda: 0\n"
        "        return g\n"
        "print(undefined_thing)\n"
        "result = some_function_name(argument_number_one, argument_number_two, argument_number_three, argument_four)\n"
    )

dump = (
    "lua vim.defer_fn(function() local st = {"
    " rnu = vim.wo.relativenumber, cul = vim.wo.cursorline,"
    " codes = vim.tbl_map(function(d) return d.code end, vim.diagnostic.get(0)),"
    " add = vim.api.nvim_get_hl(0, { name = 'GitSignsAdd', link = false }).fg,"
    " tgc = vim.o.termguicolors, colors = vim.g.colors_name or '',"
    " tokyo = package.loaded.tokyonight ~= nil }"
    # <leader>cf's format, after the screen snapshot so it cannot disturb it
    " vim.lsp.buf.format({ async = false, name = 'ruff' })"
    " st.formatted = vim.api.nvim_buf_get_lines(0, 0, -1, false)"
    " vim.fn.writefile({ vim.json.encode(st) }, '"
    + log
    + "'); vim.cmd('qa!') end, 8000)"
)

pid, fd = pty.fork()
if pid == 0:
    os.chdir(tmp)
    os.environ.update(
        COLUMNS=str(COLS), LINES=str(ROWS), TERM="xterm-256color", COLORTERM="truecolor",
        XDG_STATE_HOME=tmp,  # no theme file: the dark look, even while Samit is in light mode
    )
    os.execvp("nvim", ["nvim", src, "-c", "call cursor(3, 9)", "-c", dump])  # on `self`

fcntl.ioctl(fd, termios.TIOCSWINSZ, struct.pack("HHHH", ROWS, COLS, 0, 0))
raw = bytearray()


def pump(seconds):
    end = time.time() + seconds
    while time.time() < end:
        r, _, _ = select.select([fd], [], [], 0.05)
        if r:
            try:
                raw.extend(os.read(fd, 65536))
            except OSError:
                return


def sgr_semicolons(m):
    # nvim writes truecolor as 38:2::r:g:b (ITU form); pyte only parses 38;2;r;g;b
    return m.group(0).replace(b":2::", b":2:").replace(b":", b";")


pump(4.5)  # startup, LSP attach, ruff diagnostics
os.write(
    fd, b"lh"
)  # move off and back onto `self`: reference highlights fire on CursorMoved
pump(2.0)
screen = pyte.Screen(COLS, ROWS)
pyte.ByteStream(screen).feed(re.sub(rb"\x1b\[[0-9:;]*m", sgr_semicolons, bytes(raw)))
snap = [[screen.buffer[y][x] for x in range(COLS)] for y in range(ROWS)]
pump(3)
os.waitpid(pid, 0)
with open(log) as f:
    st = json.load(f)

with open(src) as f:
    lines = f.read().splitlines()
text = ["".join(c.data for c in row) for row in snap]
col0 = text[0].find("class Value:")
assert col0 >= 0, "buffer not on screen:\n" + "\n".join(text)

over_indent = []  # (line, col, glyph, fg, bg) drawn where the buffer has spaces
for i, line in enumerate(lines):
    lead = len(line) - len(line.lstrip(" ")) if line.strip() else 0
    for x in range(col0, col0 + lead):
        c = snap[i][x]
        if c.data != " " or c.bg != "default":
            over_indent.append((i + 1, x - col0, c.data, c.fg, c.bg))

gutters = [text[i][:col0] for i in range(len(lines))]
cursor_bg = {snap[2][x].bg for x in range(col0, COLS)}
# backgrounds on the code itself, lines 1-8 (line 9 carries a diagnostic)
code_bg = {
    (i + 1, snap[i][x].bg)
    for i, line in enumerate(lines[:8])
    for x in range(col0, col0 + len(line))
    if snap[i][x].bg != "default"
}
status = next(y for y in range(ROWS) if "NORMAL" in text[y])
with open(os.path.expanduser("~/.config/ghostty/config")) as f:
    ghostty = f.read()
with open(os.path.expanduser("~/.config/ghostty/themes/geohot-boring")) as f:
    theme = f.read()

checks = {
    "nothing drawn over indentation": not over_indent,
    "absolute line numbers": not st["rnu"]
    and all(str(i + 1) in g.split() for i, g in enumerate(gutters)),
    "no cursorline": not st["cul"] and cursor_bg == {"default"},
    "no editor background": snap[0][COLS - 2].bg == "default",
    "no statusline bar": snap[status][COLS // 2].bg == "default",
    # pyright reports the same undefined name for a lone file outside a project
    "only real errors (undefined name)": "F821" in st["codes"]
    and set(st["codes"]) <= {"F821", "reportUndefinedVariable"},
    "no highlight on other uses of `self`": not code_bg,
    "colorscheme vscode, no tokyonight": st["colors"] == "vscode"
    and not st["tokyo"]
    and st["tgc"],
    "class in VSCode keyword blue": snap[0][col0].fg == "569cd6",
    "ruff formats at 150 columns (108-char call kept whole)": "result = some_function_name(argument_number_one, argument_number_two, argument_number_three, argument_four)"
    in st["formatted"]
    # proof the format ran: ruff splits this one-liner
    and "        if data: x = 1; y = 2" not in st["formatted"],
    "gitsigns added = green": st["add"] is not None
    and (st["add"] >> 8 & 255) > max(st["add"] >> 16, st["add"] & 255),
    "ghostty on geohot-boring, background #000000": "\ntheme = geohot-boring\n"
    in ghostty
    and "\nbackground = #000000\n" in theme,
}
for name, ok in checks.items():
    print(f"{'ok  ' if ok else 'FAIL'} {name}")
if not all(checks.values()):
    print("drawn over indentation (line, col, glyph, fg, bg):", over_indent[:12])
    print("code backgrounds:", sorted(code_bg)[:8])
    print("gutters:", gutters, "cursor row bgs:", cursor_bg, "state:", st)
    print("\n".join(t.rstrip() for t in text[: len(lines) + 1]))
    sys.exit(1)
