-- hotz: vim 9.1's own dark defaults, resolved through the xterm palette.
--
-- geohot runs no colorscheme, so what his screen shows is vim's built-in
-- background=dark highlighting rendered by xterm. This reproduces that in
-- truecolor. Values came from `redir` on /usr/bin/vim 9.1 plus the 256-cube
-- arithmetic for indices 81, 121, 224 and 248. The one deviation is his
-- `highlight Comment ctermfg=green`, which replaces vim's cyan comments.

vim.cmd("highlight clear")
if vim.fn.exists("syntax_on") == 1 then vim.cmd("syntax reset") end
vim.g.colors_name = "hotz"
vim.o.background = "dark"

local c = {
  black   = "#000000",
  red     = "#cd0000",
  green   = "#00cd00", -- xterm color2, the comment green
  yellow  = "#cdcd00",
  blue    = "#0000ee",
  magenta = "#cd00cd",
  cyan    = "#00cdcd",
  grey    = "#e5e5e5",
  dgrey   = "#7f7f7f",
  bred    = "#ff0000",
  bgreen  = "#00ff00",
  byellow = "#ffff00",
  bblue   = "#5c5cff",
  bmagenta = "#ff00ff",
  bcyan   = "#00ffff",
  white   = "#ffffff",
  -- 256-cube entries vim's defaults reach for
  c81     = "#5fd7ff",
  c121    = "#87ffaf",
  c224    = "#ffd7d7",
  c248    = "#a8a8a8",
}

local hl = function(group, spec) vim.api.nvim_set_hl(0, group, spec) end

-- Background stays NONE throughout so ghostty's opacity shows through.
hl("Normal",       { fg = c.white, bg = "NONE" })
hl("NormalNC",     { fg = c.white, bg = "NONE" })
hl("NormalFloat",  { fg = c.white, bg = "NONE" })
hl("FloatBorder",  { fg = c.dgrey, bg = "NONE" })

-- The eight syntax groups vim actually defines
hl("Comment",    { fg = c.green })
hl("Constant",   { fg = c.bmagenta })
hl("Identifier", { fg = c.bcyan, bold = true })
hl("Statement",  { fg = c.byellow, bold = true })
hl("PreProc",    { fg = c.c81 })
hl("Type",       { fg = c.c121, bold = true })
hl("Special",    { fg = c.c224 })
hl("Underlined", { fg = c.bblue, underline = true })
hl("Ignore",     { fg = c.black })
hl("Error",      { fg = c.white, bg = c.bred })
hl("Todo",       { fg = c.black, bg = c.byellow })

-- UI chrome
hl("LineNr",       { fg = c.byellow, bg = "NONE" })
hl("CursorLineNr", { fg = c.byellow, bg = "NONE", bold = true })
hl("SignColumn",   { bg = "NONE" })
hl("EndOfBuffer",  { fg = c.black, bg = "NONE" })
hl("VertSplit",    { fg = c.dgrey, bg = "NONE" })
hl("WinSeparator", { fg = c.dgrey, bg = "NONE" })
hl("StatusLine",   { fg = c.white, bg = "NONE", reverse = true, bold = true })
hl("StatusLineNC", { fg = c.dgrey, bg = "NONE", reverse = true })
hl("TabLine",      { fg = c.dgrey, bg = "NONE", reverse = true })
hl("TabLineFill",  { bg = "NONE" })
hl("TabLineSel",   { fg = c.white, bg = "NONE", bold = true })
hl("Search",       { fg = c.black, bg = c.byellow })
hl("IncSearch",    { fg = c.black, bg = c.bgreen })
hl("CurSearch",    { fg = c.black, bg = c.bgreen })
hl("Visual",       { fg = c.black, bg = c.c248 })
hl("MatchParen",   { bg = c.cyan })
hl("Pmenu",        { fg = c.black, bg = c.bmagenta })
hl("PmenuSel",     { fg = c.black, bg = c.c248 })
hl("PmenuSbar",    { bg = c.dgrey })
hl("PmenuThumb",   { bg = c.white })
hl("Directory",    { fg = c.bcyan })
hl("Title",        { fg = c.bmagenta, bold = true })
hl("ModeMsg",      { fg = c.white, bold = true })
hl("MoreMsg",      { fg = c.bgreen, bold = true })
hl("Question",     { fg = c.bgreen, bold = true })
hl("WarningMsg",   { fg = c.bred })
hl("ErrorMsg",     { fg = c.white, bg = c.bred })
hl("NonText",      { fg = c.bblue, bold = true })
hl("SpecialKey",   { fg = c.bblue })
hl("Folded",       { fg = c.bcyan, bg = "NONE" })
hl("FoldColumn",   { fg = c.bcyan, bg = "NONE" })
hl("ColorColumn",  { bg = c.red })
hl("Conceal",      { fg = c.c248 })
hl("QuickFixLine", { fg = c.black, bg = c.byellow })
hl("WildMenu",     { fg = c.black, bg = c.byellow })

-- Diff
hl("DiffAdd",    { fg = c.white, bg = c.blue })
hl("DiffChange", { fg = c.white, bg = c.magenta })
hl("DiffDelete", { fg = c.bblue, bg = c.cyan, bold = true })
hl("DiffText",   { fg = c.white, bg = c.bred, bold = true })

-- Diagnostics: keep them inside the 16-color world
hl("DiagnosticError", { fg = c.bred })
hl("DiagnosticWarn",  { fg = c.byellow })
hl("DiagnosticInfo",  { fg = c.bcyan })
hl("DiagnosticHint",  { fg = c.dgrey })
hl("DiagnosticOk",    { fg = c.bgreen })
hl("DiagnosticUnderlineError", { sp = c.bred, undercurl = true })
hl("DiagnosticUnderlineWarn",  { sp = c.byellow, undercurl = true })
hl("DiagnosticUnderlineInfo",  { sp = c.bcyan, undercurl = true })
hl("DiagnosticUnderlineHint",  { sp = c.dgrey, undercurl = true })

-- gitsigns
hl("GitSignsAdd",    { fg = c.bgreen })
hl("GitSignsChange", { fg = c.byellow })
hl("GitSignsDelete", { fg = c.bred })

-- Treesitter and LSP semantic tokens ship their own palette. Collapse every
-- capture back onto the eight vim groups above, otherwise none of this shows.
local links = {
  ["@comment"] = "Comment", ["@comment.documentation"] = "Comment",
  ["@string"] = "Constant", ["@string.escape"] = "Special",
  ["@string.regexp"] = "Special", ["@character"] = "Constant",
  ["@number"] = "Constant", ["@number.float"] = "Constant",
  ["@boolean"] = "Constant", ["@constant"] = "Constant",
  ["@constant.builtin"] = "Constant", ["@constant.macro"] = "PreProc",
  ["@variable"] = "Normal", ["@variable.builtin"] = "Identifier",
  ["@variable.parameter"] = "Identifier", ["@variable.member"] = "Identifier",
  ["@field"] = "Identifier", ["@property"] = "Identifier",
  ["@function"] = "Identifier", ["@function.builtin"] = "Identifier",
  ["@function.call"] = "Identifier", ["@function.macro"] = "PreProc",
  ["@method"] = "Identifier", ["@method.call"] = "Identifier",
  ["@constructor"] = "Identifier",
  ["@keyword"] = "Statement", ["@keyword.function"] = "Statement",
  ["@keyword.operator"] = "Statement", ["@keyword.return"] = "Statement",
  ["@keyword.import"] = "PreProc", ["@keyword.conditional"] = "Statement",
  ["@keyword.repeat"] = "Statement", ["@keyword.exception"] = "Statement",
  ["@conditional"] = "Statement", ["@repeat"] = "Statement",
  ["@operator"] = "Statement", ["@include"] = "PreProc",
  ["@preproc"] = "PreProc", ["@define"] = "PreProc",
  ["@type"] = "Type", ["@type.builtin"] = "Type",
  ["@type.definition"] = "Type", ["@type.qualifier"] = "Type",
  ["@storageclass"] = "Type", ["@attribute"] = "PreProc",
  ["@punctuation.delimiter"] = "Normal", ["@punctuation.bracket"] = "Normal",
  ["@punctuation.special"] = "Special",
  ["@tag"] = "Statement", ["@tag.attribute"] = "Identifier",
  ["@tag.delimiter"] = "Normal", ["@label"] = "Statement",
  ["@namespace"] = "Identifier", ["@module"] = "Identifier",
  ["@text"] = "Normal", ["@markup"] = "Normal",
  ["@markup.heading"] = "Title", ["@markup.link"] = "Underlined",
  ["@markup.raw"] = "Constant", ["@markup.list"] = "Statement",
  ["@markup.strong"] = "Statement", ["@markup.italic"] = "Identifier",
  ["@diff.plus"] = "DiffAdd", ["@diff.minus"] = "DiffDelete",
  ["@lsp.type.class"] = "Type", ["@lsp.type.enum"] = "Type",
  ["@lsp.type.interface"] = "Type", ["@lsp.type.struct"] = "Type",
  ["@lsp.type.typeParameter"] = "Type", ["@lsp.type.parameter"] = "Identifier",
  ["@lsp.type.variable"] = "Normal", ["@lsp.type.property"] = "Identifier",
  ["@lsp.type.function"] = "Identifier", ["@lsp.type.method"] = "Identifier",
  ["@lsp.type.macro"] = "PreProc", ["@lsp.type.keyword"] = "Statement",
  ["@lsp.type.comment"] = "Comment", ["@lsp.type.string"] = "Constant",
  ["@lsp.type.number"] = "Constant", ["@lsp.type.decorator"] = "PreProc",
  ["@lsp.type.namespace"] = "Identifier", ["@lsp.type.enumMember"] = "Constant",
}
for group, target in pairs(links) do hl(group, { link = target }) end

-- neo-tree, kept flat so the sidebar reads like the rest of the screen
hl("NeoTreeNormal",     { fg = c.white, bg = "NONE" })
hl("NeoTreeNormalNC",   { fg = c.white, bg = "NONE" })
hl("NeoTreeDirectoryName", { fg = c.bcyan })
hl("NeoTreeDirectoryIcon", { fg = c.bcyan })
hl("NeoTreeRootName",   { fg = c.bmagenta, bold = true })
hl("NeoTreeFileName",   { fg = c.white })
hl("NeoTreeIndentMarker", { fg = c.dgrey })
hl("NeoTreeGitAdded",    { fg = c.bgreen })
hl("NeoTreeGitModified", { fg = c.byellow })
hl("NeoTreeGitDeleted",  { fg = c.bred })
hl("NeoTreeGitUntracked", { fg = c.dgrey })
hl("NeoTreeWinSeparator", { fg = c.dgrey, bg = "NONE" })

-- telescope
hl("TelescopeNormal",       { fg = c.white, bg = "NONE" })
hl("TelescopeBorder",       { fg = c.dgrey, bg = "NONE" })
hl("TelescopeSelection",    { fg = c.black, bg = c.c248 })
hl("TelescopeMatching",     { fg = c.byellow, bold = true })
hl("TelescopePromptPrefix", { fg = c.bmagenta })
