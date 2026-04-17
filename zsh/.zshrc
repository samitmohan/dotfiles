typeset -U PATH path   # deduplicate PATH automatically
autoload -U colors && colors
autoload -U compinit && compinit
autoload edit-command-line
zmodload zsh/complist

if [[ -t 0 ]]; then
  bindkey -e
  zle -N edit-command-line
  bindkey '^Xe' edit-command-line
  zle -N finder
  bindkey '^f' finder
fi

# --- Options ---
setopt PROMPT_SUBST
setopt AUTO_CD              # type dir name to cd into it
setopt NO_BEEP
setopt CORRECT              # spell correction on commands
setopt GLOB_DOTS            # include dotfiles in globs

# --- History ---
HISTFILE=~/.zsh_history
HISTSIZE=50000
SAVEHIST=50000
setopt SHARE_HISTORY        # sync across sessions
setopt HIST_IGNORE_DUPS     # no consecutive duplicates
setopt HIST_IGNORE_SPACE    # commands starting with space not saved
setopt HIST_EXPIRE_DUPS_FIRST
setopt HIST_VERIFY          # expand !! before executing
export HISTIGNORE='exit:cd:ls:bg:fg:history:f:fd:vim'

# --- Completion ---
_comp_options+=(globdots)
zstyle ':completion:*' menu select
zstyle ':completion:*' matcher-list 'm:{a-z}={A-Z}'
zstyle ':completion:*' list-colors "${(s.:.)LS_COLORS}"
zstyle ':completion:*' group-name ''
zstyle ':completion:*:descriptions' format '%F{yellow}-- %d --%f'

# --- Prompt ---
_git_branch() {
  git branch 2>/dev/null | awk '/^\*/ {print " " $2}'
}
PS1="%{$fg[magenta]%}%~%{$fg[cyan]%}\$(_git_branch)%{$fg[red]%} %{$reset_color%}$%b "

# --- Environment ---
export PATH="$HOME/.local/share/bob/nvim-bin/:$PATH"
export PATH="$HOME/Library/Python/3.9/bin/:$PATH"
export PATH="$HOME/.local/bin:$PATH"
export PATH="$HOME/.bun/bin:$PATH"
export PATH="$HOME/.config/emacs/bin/:$PATH"
export RIPGREP_CONFIG_PATH="$HOME/.config/ripgrep/rgrc"
export EDITOR="nvim"
export MANPAGER="nvim +Man!"
export MAILSYNC_MUTE=1
export FZF_DEFAULT_OPTS='--height 40% --layout=reverse --border'

# --- Tools ---
# Cache fzf init - regenerate only when fzf binary changes
_fzf_cache=~/.cache/fzf-init.zsh
if [[ ! -f "$_fzf_cache" || "$(command -v fzf)" -nt "$_fzf_cache" ]]; then
  fzf --zsh > "$_fzf_cache"
fi
source "$_fzf_cache"
eval "$(zoxide init zsh)"

# --- NVM (lazy loaded) ---
lazy_load_nvm() {
  unset -f node nvm npm
  export NVM_DIR=~/.nvm
  [[ -s "$NVM_DIR/nvm.sh" ]] && source "$NVM_DIR/nvm.sh"
  [[ -s "$NVM_DIR/bash_completion" ]] && source "$NVM_DIR/bash_completion"
}
node() { lazy_load_nvm; node "$@" }
nvm()  { lazy_load_nvm; nvm "$@" }
npm()  { lazy_load_nvm; npm "$@" }

# --- Functions ---
finder() { open . }
mkcd()   { mkdir -p "$1" && cd "$1" }
normalize() {
  ffmpeg -i "$1" -af loudnorm=I=-14:TP=-1.0:LRA=11 -c:v copy -c:a aac -b:a 192k output.mp4
}

# --- Aliases ---
alias cat="bat --paging=never"
alias venv="source .venv/bin/activate"
alias vim="nvim"
alias vi="nvim"
alias ls="eza --icons --sort=modified --group-directories-first"
alias ll="eza -l --git --icons --sort=modified --group-directories-first"
alias src="source ~/.zshrc"
alias lg="lazygit"
alias wiki="cd ~/personal/wiki && uv run app.py"
alias wikiq="cd ~/personal/wiki && uv run search.py"
alias windex="cd ~/personal/wiki && uv run search.py index"

# --- Git ---
alias gs="git status -s"
alias ga="git add"
alias gc="git commit"
alias gp="git push"
alias gl="git log --oneline --graph --decorate -20"
alias gd="git diff"
alias gco="git checkout"
alias gb="git branch"

# --- Tmux ---
alias t="tmux attach 2>/dev/null || tmux new -s main"
alias tl="tmux ls"
tn() { tmux new -s "${1:-main}" }
ta() { tmux attach -t "$1" }

# --- uv ---
alias uvr="uv run"
alias uvi="uv pip install"
alias uvs="uv sync"

# --- GPU servers ---
alias bqa1="ssh cv-gpu-2@bqa1"
alias bqa3="ssh cv-gpu-2@bqa3"

# --- ML ---
alias gpu="watch -n 1 nvidia-smi"

# --- Misc ---
REPORTTIME=5  # print time for commands taking >5s

# --- Plugins (load last) ---
source /opt/homebrew/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh
source /opt/homebrew/share/zsh-autosuggestions/zsh-autosuggestions.zsh
bindkey '^ ' autosuggest-accept  # ctrl+space accepts suggestion
source /opt/homebrew/share/zsh-history-substring-search/zsh-history-substring-search.zsh
bindkey '^[[A' history-substring-search-up    # up arrow
bindkey '^[[B' history-substring-search-down  # down arrow
