# Interactive zsh config. One file for macOS, WSL, and Linux — OS-specific
# bits branch at runtime in the "OS-specific" section below.
# Env vars and PATH live in ~/.zshenv (loaded by all shells, not just
# interactive ones).

# If not running interactively, don't do anything
[[ $- != *i* ]] && return

# --- Zsh Options ---
bindkey -e

setopt COMBINING_CHARS
setopt MENU_COMPLETE
setopt AUTO_MENU
setopt COMPLETE_IN_WORD
setopt ALWAYS_TO_END
setopt CHASE_LINKS
setopt SHARE_HISTORY
setopt APPEND_HISTORY
setopt HIST_IGNORE_DUPS
setopt HIST_IGNORE_ALL_DUPS
setopt HIST_REDUCE_BLANKS
setopt HIST_VERIFY
setopt EXTENDED_GLOB
setopt INTERACTIVE_COMMENTS
setopt AUTO_CD
unsetopt BEEP

# --- History ---
HISTSIZE=32768
SAVEHIST=32768
HISTFILE=${ZDOTDIR:-$HOME}/.zsh_history

# Arrow keys: history search matching current input (CSI + SS3 / app mode)
bindkey "^[[A" history-search-backward
bindkey "^[OA" history-search-backward
bindkey "^[[B" history-search-forward
bindkey "^[OB" history-search-forward
bindkey "^[[C" forward-char
bindkey "^[OC" forward-char
bindkey "^[[D" backward-char
bindkey "^[OD" backward-char

# --- Completion ---
autoload -Uz compinit
if [[ -n $ZDOTDIR/.zcompdump(#qN.mh+24) ]]; then
  compinit
else
  compinit -C
fi

zstyle ':completion:*' matcher-list 'm:{a-zA-Z}={A-Za-z}' 'r:|=* l:|=*'
zstyle ':completion:*' match-hidden-files off
zstyle ':completion:*' list-prompt ''
zstyle ':completion:*' select-prompt ''
zstyle ':completion:*' file-list all
zstyle ':completion:*' list-colors "${(s.:.)LS_COLORS}"
zstyle ':completion:*' menu select

# --- Aliases ---
alias vim=nvim
alias v='vim'
n() { if [[ $# -eq 0 ]]; then nvim .; else nvim "$@"; fi; }

alias ls='eza -lh --group-directories-first --icons=auto'
alias lsa='ls -a'
alias tree='eza -T --group-directories-first --icons=auto'
alias neofetch='fastfetch'

alias ..='cd ..'
alias ...='cd ../..'
alias ....='cd ../../..'

# --- Dotfiles (mise dotfiles; live files are symlinks into the repo) ---
DOTFILES=~/github/erlorenz/dotfiles
# Editing a config edits the repo. dots = git in that repo:
#   dots st / dots diff / dotsync (commit+push) / dotpull (pull+relink)
alias dots='git -C $DOTFILES'
alias dotpull='git -C $DOTFILES pull --ff-only && mise dot apply'
dotsync() {
  local status_out ahead
  status_out=$(git -C $DOTFILES status --short)
  if [[ -n $status_out ]]; then
    print -r -- "$status_out"
    printf "Commit and push to public dotfiles repo? [y/N] "
    read -q || { echo; return 1; }
    echo
    git -C $DOTFILES add -A &&
      git -C $DOTFILES commit -m "sync from ${HOST%%.*}" || return
  fi
  ahead=$(git -C $DOTFILES rev-list --count '@{u}..HEAD' 2>/dev/null) || ahead=0
  if (( ahead > 0 )); then
    git -C $DOTFILES push
  elif [[ -z $status_out ]]; then
    echo "dotfiles: already up to date"
  fi
}

# Nudge once an hour if dotfiles have uncommitted or unpushed changes,
# so syncing doesn't rely on memory.
_dots_nudge() {
  local stamp=$XDG_CACHE_HOME/dots-nudge
  [[ -n $stamp(#qN.mh-1) ]] && return
  [[ -d $DOTFILES/.git ]] || return
  local dirty ahead
  dirty=$(git -C $DOTFILES status --porcelain 2>/dev/null | wc -l | tr -d ' ')
  ahead=$(git -C $DOTFILES rev-list --count '@{u}..HEAD' 2>/dev/null) || ahead=0
  if (( dirty > 0 || ahead > 0 )); then
    print -P "%F{yellow}dotfiles: ${dirty} uncommitted, ${ahead} unpushed — run dotsync%f"
  fi
  mkdir -p ${stamp:h} && touch $stamp
}
_dots_nudge

# Fuzzy find
alias ff="fzf --preview 'bat --style=numbers --color=always {}'"
alias eff='$EDITOR $(ff)'

# Git
alias g='git'
alias gcm='git commit -m'
alias gcam='git commit -a -m'
alias gcad='git commit -a --amend'

# Smart cd (zoxide fallback)
alias cd="zd"
zd() {
  if [[ $# -eq 0 ]]; then
    builtin cd ~ && return
  elif [[ -d $1 ]]; then
    builtin cd "$1"
  else
    z "$@" && printf "%s " "->" && pwd || echo "Error: Directory not found"
  fi
}

# Tools
alias c='claude'
alias cx='printf "\033[2J\033[3J\033[H" && claude --permission-mode auto'
alias cy='codex --approve-for-me'
alias ca='agy --mode auto --dangerously-skip-permissions'
alias oc='opencode'
alias d='docker'

# --- OS-specific ---
if [[ $OSTYPE == darwin* ]]; then
  # macOS /etc/zprofile runs path_helper after .zshenv, moving /usr/bin ahead
  # of user/Homebrew paths. Re-prepend them before tool inits (path is unique).
  path=(
    $HOME/{,s}bin(N)
    $HOME/.local/{,s}bin(N)
    /opt/{homebrew,local}/{,s}bin(N)
    /usr/local/{,s}bin(N)
    $HOME/go/bin(N)
    $path
  )
  # OrbStack: command-line tools and docker integration
  source ~/.orbstack/shell/init.zsh 2>/dev/null || :
elif [[ -n $WSL_DISTRO_NAME ]]; then
  alias explorer='explorer.exe .'  # Windows Explorer at the current dir
  # Links (gh auth login, etc.) open in the Windows browser. wslview: apt wslu
  command -v wslview >/dev/null && export BROWSER=wslview
fi

# Clipboard pipes: pbcopy / pbpaste on every OS (native on macOS). Only for
# pipes like `cat file | pbcopy`; nvim uses OSC52 and the terminal handles
# mouse selection.
if [[ -n $WSL_DISTRO_NAME ]]; then
  # clip.exe and PowerShell assume the Windows codepage and mangle anything
  # non-ASCII, so convert to/from UTF-8 explicitly.
  pbcopy() { iconv -f UTF-8 -t UTF-16LE | clip.exe; }
  pbpaste() {
    powershell.exe -NoProfile -Command \
      '[Console]::OutputEncoding=[Text.Encoding]::UTF8; Get-Clipboard -Raw' | tr -d '\r'
  }
elif [[ $OSTYPE == linux* ]] && command -v wl-copy >/dev/null; then
  alias pbcopy='wl-copy'
  alias pbpaste='wl-paste'
fi

# --- Azure ---
# Azure SDK tools (sops, etc.) sign in as the `az login` user even when a
# project puts application credentials in the shell.
export AZURE_TOKEN_CREDENTIALS="${AZURE_TOKEN_CREDENTIALS:-AzureCLICredential}"

# --- WSL DNS ---
# WSL's DNS server refuses lookups that carry EDNS0, which Go programs (gh,
# sops, ...) always send: "server misbehaving". Must precede the tool inits.
# Check the kernel: shells under systemd (herdr) don't have WSL_DISTRO_NAME.
if [[ -r /proc/sys/kernel/osrelease && $(</proc/sys/kernel/osrelease) == *microsoft* ]]; then
  export GODEBUG="${GODEBUG:-netedns0=0}"
fi

# --- Tool Inits ---
command -v mise >/dev/null && eval "$(mise activate zsh)"
command -v starship >/dev/null && eval "$(starship init zsh)"
command -v zoxide >/dev/null && eval "$(zoxide init zsh)"
command -v fzf >/dev/null && source <(fzf --zsh)

# --- Plugins (cloned by `mise run bootstrap`; same path on every OS) ---
[[ -f $XDG_DATA_HOME/zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh ]] \
  && source $XDG_DATA_HOME/zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh

# --- Local Overrides (machine-specific, never synced) ---
[[ -f $ZDOTDIR/local.zsh ]] && source $ZDOTDIR/local.zsh
