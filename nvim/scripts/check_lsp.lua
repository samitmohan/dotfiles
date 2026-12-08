-- Drives the real config: opens a file, waits for its language server, asks
-- for completion where a line ends in `<module>.` and resolves the docs of a
-- few names, the same requests blink makes when the menu opens.
--
-- Python (needs a project with a .venv holding torch):
--   nvim --headless probe.py -c "luafile ~/.config/nvim/scripts/check_lsp.lua"
--   probe.py:  import torch / torch.
-- C:
--   nvim --headless probe.c -c "luafile ~/.config/nvim/scripts/check_lsp.lua"
--   probe.c:   #include <stdio.h> / int main(void) { pri }
--
-- Exits non-zero (cq) on failure.

local ft = vim.bo.filetype
local want = ({
  python = { server = "pyright", names = { "zeros", "tensor", "matmul", "nn", "no_grad" }, docs = { "zeros", "matmul" } },
  c = { server = "clangd", names = { "printf" }, docs = { "printf" } },
})[ft]
if not want then
  print("check_lsp: no expectations for filetype " .. ft)
  vim.cmd("cq")
end

local function fail(msg)
  io.stdout:write("FAIL " .. msg .. "\n")
  vim.cmd("cq")
end

local client
vim.wait(30000, function()
  client = vim.lsp.get_clients({ bufnr = 0, name = want.server })[1]
  return client ~= nil and client.initialized
end, 100)
if not client then fail(want.server .. " did not attach") end
if ft == "python" then
  local py = ((client.settings or {}).python or {}).pythonPath
  io.stdout:write("pythonPath: " .. tostring(py) .. "\n")
end

-- Completion at the end of the last line ending in `.` (python) or the
-- partial identifier (C).
local lines = vim.api.nvim_buf_get_lines(0, 0, -1, false)
local row, col
for i = #lines, 1, -1 do
  local l = lines[i]
  if (ft == "python" and l:match("%.$")) or (ft == "c" and l:match("pri")) then
    row = i - 1
    col = ft == "python" and #l or (l:find("pri") + 2)
    break
  end
end
if not row then fail("no completion probe line in buffer") end

local params = { textDocument = vim.lsp.util.make_text_document_params(0), position = { line = row, character = col } }
local items
for attempt = 1, 20 do -- the server may still be indexing; ask again
  local t0 = vim.uv.hrtime()
  local res = client:request_sync("textDocument/completion", params, 30000, 0)
  local ms = (vim.uv.hrtime() - t0) / 1e6
  local result = res and res.result
  items = result and (result.items or result) or {}
  io.stdout:write(("completion attempt %d: %d items in %.0f ms\n"):format(attempt, #items, ms))
  if #items > 0 then break end
  vim.wait(1000)
end

local by_label = {}
for _, it in ipairs(items) do by_label[(it.filterText or it.label):gsub("^%s+", "")] = it end
local missing = vim.tbl_filter(function(n) return by_label[n] == nil end, want.names)
if #missing > 0 then fail("missing from completion: " .. table.concat(missing, ", ")) end

-- clangd sends docs on the item itself (no resolveProvider); pyright only
-- sends them from completionItem/resolve.
for _, name in ipairs(want.docs) do
  local doc = by_label[name].documentation
  if not doc then
    local res = client:request_sync("completionItem/resolve", by_label[name], 10000, 0)
    doc = res and res.result and res.result.documentation
  end
  local text = type(doc) == "table" and doc.value or doc
  if not text or text == "" then fail("no docs for " .. name) end
  io.stdout:write(("docs %-8s %d chars: %s\n"):format(name, #text, (text:gsub("%s+", " ")):sub(1, 90)))
end

io.stdout:write("OK " .. want.server .. "\n")
vim.cmd("qa!")
