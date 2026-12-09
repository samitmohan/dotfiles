# NeoVim Configuration

NeoVim 0.12 config for Python and C, with VSCode keys, running in cmux (ghostty).
Colors are geohot's: his omarchy-boring-theme in ghostty (`themes/geohot-boring`, pure black) and VSCode Dark Modern in nvim (vscode.nvim, transparent).

## Requirements

- NeoVim 0.12+
- ripgrep, fd, lazygit (`brew install ripgrep fd lazygit`)
- uv (runs files, ipython and debugpy)
- Xcode command line tools (clangd, lldb-dap)
- cmux, for the code runner panes

## Keys

Leader is `Space`. `<leader>fk` searches every key mapping.

| VSCode key | Also | Action |
|-----|-----|--------|
| Cmd+P | `<leader>fp` | Find files from the current file's dir (C-o up, C-b root, C-g grep) |
| | `<leader>ff` / `<leader>fg` | Find files / live grep from cwd |
| | `<leader>fk` | Keymaps (command palette) |
| | `<leader>fs` | Symbols in file |
| Cmd+B | `Ctrl+T`, `<leader>t` | File tree |
| | Enter on a .png/.jpg | Shows the image (kitty graphics in ghostty/cmux, works over ssh; JPG needs ImageMagick) |
| Cmd+S | | Save |
| Cmd+/ | `gcc` / `gc` | Toggle comment |
| Shift+Option+F | `<leader>cf` | Format file (no format on save) |
| Cmd+R | `<leader>rr` | Run file in the cmux run pane |
| Cmd+Shift+R | | Run file, timed (shell `time` on the run only; `%run -t` inside ipython) |
| | `:!uv add --script % --python 3.12 <pkg>` | Declare a package the script needs; Cmd+R then runs on exactly what the file declares |
| Cmd+Shift+K | | Light/dark for cmux and every nvim (ecnerwala's solarized light) |
| Cmd+Enter | `<leader>rc` | Run `# %%` cell or selection in ipython |
| | `<leader>rp`, `:RunPane` | Pick which cmux pane runs code |
| F12 | `gd` | Go to definition |
| Shift+F12 | `gr` | References |
| F2 | `<leader>rn` | Rename |
| | `K` | Hover docs |
| | `<leader>ca` | Code action |
| | `<leader>ci` | Toggle inlay hints |
| | `<leader>q` | Problems (quickfix list, Enter jumps) |
| F5 / Shift+F5 | `<leader>dc` / `<leader>dq` | Debug start-continue / stop |
| F9 | `<leader>db` | Breakpoint |
| F10 / F11 / Shift+F11 | `<leader>dn` / `di` / `do` | Step over / into / out |
| | `<leader>du`, `<leader>de` | Debug panels, eval |
| | `<leader>gg` | lazygit |
| | `]h` `[h`, `<leader>gh`, `<leader>gb` | Git hunks, stage hunk, blame |
| | `<leader>cc` / `<leader>cv` | Claude Code in a cmux split |
| | `<leader>yf` | Copy path:line |

Completion: Enter or Tab accepts, docs show beside the menu, Ctrl+Space opens it.

## Checks

See CLAUDE.md, section Verify.
