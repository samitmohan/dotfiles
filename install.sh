#!/usr/bin/env bash
# install.sh - bootstrap a new machine from scratch
# usage: git clone https://github.com/samitmohan/dotfiles ~/config-repo && bash ~/config-repo/install.sh

set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "==> Homebrew"
if ! command -v brew &>/dev/null; then
    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
fi
brew bundle --file="$REPO/Brewfile"

echo "==> Symlinks"
bash "$REPO/scripts/link.sh"

echo "==> zsh history-substring-search"
# key bindings are in .zshrc - nothing to do here

echo "==> macOS defaults"
# Key repeat - fast, no press-and-hold (critical for vim)
defaults write NSGlobalDomain KeyRepeat -int 1
defaults write NSGlobalDomain InitialKeyRepeat -int 10
defaults write NSGlobalDomain ApplePressAndHoldEnabled -bool false

echo ""
echo "Done. Open a new terminal to apply zsh changes."
