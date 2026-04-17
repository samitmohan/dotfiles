#!/usr/bin/env bash
# link.sh - symlink config-repo into system locations
# run: bash ~/config-repo/scripts/link.sh
# safe to re-run: backs up existing files, skips existing symlinks

set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BACKUP_DIR="$HOME/.config-backup/$(date +%Y%m%d_%H%M%S)"

link() {
    local src="$1"
    local dst="$2"

    # already correct symlink - skip
    if [[ -L "$dst" && "$(readlink "$dst")" == "$src" ]]; then
        echo "ok   $dst"
        return
    fi

    # backup existing real file/dir
    if [[ -e "$dst" && ! -L "$dst" ]]; then
        mkdir -p "$BACKUP_DIR"
        mv "$dst" "$BACKUP_DIR/"
        echo "bak  $dst -> $BACKUP_DIR/$(basename "$dst")"
    fi

    # remove stale symlink
    [[ -L "$dst" ]] && rm "$dst"

    mkdir -p "$(dirname "$dst")"
    ln -s "$src" "$dst"
    echo "link $dst -> $src"
}

# --- home dir files ---
link "$REPO/zsh/.zshrc"   "$HOME/.zshrc"
link "$REPO/zsh/.zshenv"  "$HOME/.zshenv"

# --- ~/.config dirs (whole directory) ---
for dir in nvim ghostty yazi tmux; do
    link "$REPO/$dir" "$HOME/.config/$dir"
done

# --- ~/.config dirs (single file, preserve dir for tool-managed siblings) ---
mkdir -p "$HOME/.config/git"
link "$REPO/git/ignore" "$HOME/.config/git/ignore"

mkdir -p "$HOME/.config/ripgrep"
link "$REPO/ripgrep/rgrc" "$HOME/.config/ripgrep/rgrc"

mkdir -p "$HOME/.config/btop"
link "$REPO/btop/btop.conf" "$HOME/.config/btop/btop.conf"

# karabiner: symlink json file only (automatic_backups lives alongside it)
mkdir -p "$HOME/.config/karabiner"
link "$REPO/karabiner/karabiner.json" "$HOME/.config/karabiner/karabiner.json"

# sioyek: XDG or ~/.config/sioyek
mkdir -p "$HOME/.config/sioyek"
link "$REPO/sioyek/keys_user.config"  "$HOME/.config/sioyek/keys_user.config"
link "$REPO/sioyek/prefs_user.config" "$HOME/.config/sioyek/prefs_user.config"

# srhd
mkdir -p "$HOME/.config/srhd"
link "$REPO/srhd/srhd.toml" "$HOME/.config/srhd/srhd.toml"

# timewarrior (uses ~/.timewarrior by default)
mkdir -p "$HOME/.timewarrior"
link "$REPO/timewarrior/timewarrior.cfg" "$HOME/.timewarrior/timewarrior.cfg"

# obsidian plugins and themes
OBSIDIAN="$HOME/personal/wiki/.obsidian"
mkdir -p "$OBSIDIAN/themes"
for plugin in obsidian-latex-suite system3-relay; do
    link "$REPO/plugins/$plugin" "$OBSIDIAN/plugins/$plugin"
done
for theme in AnuPpuccin Atom Typewriter; do
    link "$REPO/themes/$theme" "$OBSIDIAN/themes/$theme"
done

# gitconfig
link "$REPO/git/.gitconfig" "$HOME/.gitconfig"

# vscode
VSCODE="$HOME/Library/Application Support/Code/User"
mkdir -p "$VSCODE"
link "$REPO/vscode/settings.json"    "$VSCODE/settings.json"
link "$REPO/vscode/keybindings.json" "$VSCODE/keybindings.json"

# update gitconfig excludesfile to point at repo
git config --global core.excludesfile "$REPO/git/ignore"
echo "set  core.excludesfile -> $REPO/git/ignore"

echo ""
echo "done. backups (if any): $BACKUP_DIR"
