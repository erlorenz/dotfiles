# .zshenv

# --- Editor Setup ---
export EDITOR=nvim
export VISUAL=nvim

# --- XDG Base Directory Standards ---
export XDG_CONFIG_HOME=${XDG_CONFIG_HOME:-$HOME/.config}
export XDG_DATA_HOME=${XDG_DATA_HOME:-$HOME/.local/share}
export XDG_CACHE_HOME=${XDG_CACHE_HOME:-$HOME/.cache}

# --- Zsh Config Location ---
export ZDOTDIR=${ZDOTDIR:-$XDG_CONFIG_HOME/zsh}

# --- Path Configuration ---
typeset -gU path fpath

# Define path using the (N) flag (Null Glob).
# Zsh will silently ignore directories that do not exist.
path=(
  $HOME/{,s}bin(N)
  $HOME/.local/{,s}bin(N)
  # macOS Homebrew & MacPorts
  /opt/{homebrew,local}/{,s}bin(N)

  # Standard System Paths
  /usr/local/{,s}bin(N)

  # Language specific
  $HOME/go/bin(N)

  # mise shims (for non-interactive contexts: VSCode, cron, scripts)
  $HOME/.local/share/mise/shims(N)

  # Append existing system path
  $path
)

# --- SSH Agent ---
# Guarded with -S (socket exists) so fresh machines or machines without
# 1Password keep their default agent, and non-interactive shells get it too.
if [[ $OSTYPE == darwin* && -S $XDG_CONFIG_HOME/op/agent.sock ]]; then
  export SSH_AUTH_SOCK=$XDG_CONFIG_HOME/op/agent.sock
elif [[ -n $WSL_DISTRO_NAME && -S ${XDG_RUNTIME_DIR:-}/1password-agent.sock ]]; then
  export SSH_AUTH_SOCK=$XDG_RUNTIME_DIR/1password-agent.sock
fi



