# nvim config

Samit's editor: ML/AI from scratch in Python, sometimes C. VSCode habits.

## Rules

- No format on save. Formatting is manual (`<leader>cf`, Shift+Option+F). `scripts/check_keys.py` saves an unformatted line and fails if it changes.
- Terminal is cmux (ghostty underneath), never tmux. Pane automation goes through the `cmux` CLI, see `lua/runner.lua`. No tmux plugins or `tmux` calls.
- Look is geohot's: his omarchy-boring-theme (github.com/geohot/omarchy-boring-theme) is a pure black terminal plus VSCode "Dark Modern". Terminal: `~/.config/ghostty/themes/geohot-boring`, his alacritty.toml colors, background #000000. cmux's own `~/Library/Application Support/com.cmuxterm.app/config.ghostty` loads after the ghostty config and overrides `theme`, so set it with `cmux themes set geohot-boring`, never by hand. nvim: vscode.nvim (Dark Modern colors), `transparent = true` and StatusLine without a fill, so everything sits on the black. Never tokyonight, nothing grey. No relativenumber, no cursorline, no indent guides or scope line, no highlight on other uses of the word under the cursor (snacks words off). ruff selects only E9, F63, F7, F82: errors that break the code, no style suggestions. UI stays ASCII: neo-tree symbols, lualine icons off. `scripts/check_ui.py` fails if any of this drifts.
- Light mode is Cmd+Shift+K, the only exception to the black look: ecnerwala's solarized light. `theme-toggle` (samitmohan-dotfiles/bin, symlinked into ~/.local/bin) writes light/dark to ~/.local/state/theme, runs `cmux themes set ecnerwala-solarized-light` or `geohot-boring`, and sends every nvim SIGUSR1; `lua/theme.lua` re-reads the file and loads solarized8 (his settings: background light, solarized_visibility low) or vscode, and swaps lualine to match. The Signal autocmd needs `nested = true` or lazy.nvim never loads solarized8. The zsh prompt binds the same chord in ~/.zshrc. `scripts/check_theme.lua` drives the switch.
- Cmd+R on python: a script with a PEP 723 header (`uv add --script f.py --python 3.12 <pkg>`) runs via `uv sync --script` + `uv run --script` on exactly its declared deps. Otherwise it activates a venv in the run pane: `$VIRTUAL_ENV`, else the nearest `.venv`/`venv` walking up, else `uv sync` at the nearest pyproject.toml, else a new `.venv` on 3.12 next to the file (uv's default here is free-threaded 3.14t). Nothing gets installed that the file or its project did not declare: no guessing package names from imports. Cmd+Shift+R is the same run under the shell's `time`.
- Python lines run to 150 characters: ruff `lineLength = 150` (tinygrad's limit). LSPs are pyright, ruff, clangd only; no lua_ls or rust-analyzer. Files: neo-tree on Cmd+B, no oil, no undotree.
- Keys: VSCode chord first, vim/leader key alongside. A Cmd chord needs three pieces: a `csi:<codepoint>;9u` keybind in the ghostty config, the cmux default moved off it in `~/.config/cmux/cmux.json`, and a `<D-x>` map here.
- pyright must stay >= 1.1.414. 1.1.409 drops `zeros` and `tensor` from `torch.` completion.

## Verify

```
nvim -l scripts/check_runner.lua
uv run --no-project python scripts/check_keys.py
uv run --no-project --with pyte python scripts/check_ui.py
nvim --headless <probe.py in a project with torch> -c "luafile scripts/check_lsp.lua"
nvim --headless <probe.c> -c "luafile scripts/check_lsp.lua"
XDG_STATE_HOME=$(mktemp -d) nvim --headless -c "luafile scripts/check_theme.lua"
```
