-- Directory-scoped file/text picker for Super+P.
--
-- Opens in the directory of the file you are looking at, not the session cwd,
-- because that is almost always the directory you meant. From inside the
-- picker: C-o climbs one level (the `..` case), C-b jumps back to the project
-- root, C-g switches to a live grep over whatever directory you landed on.
-- The prompt title always names the current directory so you can see where you
-- are after a few climbs.

local M = {}

local files, grep

local function here()
  local dir = vim.fn.expand("%:p:h")
  if dir == "" or vim.fn.isdirectory(dir) == 0 then dir = vim.fn.getcwd() end
  return dir
end

local function root()
  return vim.fs.root(0, { ".git", ".hg", "package.json", "pyproject.toml", "Cargo.toml" })
    or vim.fn.getcwd()
end

local function title(kind, dir)
  return kind .. ": " .. vim.fn.fnamemodify(dir, ":~") .. "  [C-o up  C-b root  C-g grep]"
end

-- Every reopen is a fresh picker, so `dir` is threaded through explicitly
-- rather than read back off the closed picker's state.
local function nav(dir, self, other)
  local actions = require("telescope.actions")
  return function(_, map)
    map({ "i", "n" }, "<C-o>", function(bufnr)
      local up = vim.fn.fnamemodify(dir, ":h")
      actions.close(bufnr)
      -- fnamemodify(":h") on "/" returns "/", so this stops at the root
      -- instead of looping.
      self(up)
    end)
    map({ "i", "n" }, "<C-b>", function(bufnr)
      actions.close(bufnr)
      self(root())
    end)
    map({ "i", "n" }, "<C-g>", function(bufnr)
      actions.close(bufnr)
      other(dir)
    end)
    return true
  end
end

files = function(dir)
  dir = dir or here()
  require("telescope.builtin").find_files({
    cwd = dir,
    prompt_title = title("files", dir),
    hidden = true,
    attach_mappings = nav(dir, files, grep),
  })
end

grep = function(dir)
  dir = dir or here()
  require("telescope.builtin").live_grep({
    cwd = dir,
    prompt_title = title("grep", dir),
    attach_mappings = nav(dir, grep, files),
  })
end

M.files = files
M.grep = grep
M.here = here
M.root = root
return M
