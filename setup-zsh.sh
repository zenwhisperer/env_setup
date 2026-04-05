#!/usr/bin/env bash
# setup-zsh.sh — Install and configure zsh + oh-my-zsh + plugins
# Safe to re-run; skips steps that are already done.

set -euo pipefail

RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; CYAN='\033[0;36m'; NC='\033[0m'
info()    { echo -e "${CYAN}[INFO]${NC}  $*"; }
success() { echo -e "${GREEN}[OK]${NC}    $*"; }
warn()    { echo -e "${YELLOW}[WARN]${NC}  $*"; }
die()     { echo -e "${RED}[ERROR]${NC} $*" >&2; exit 1; }

# ─── 1. Install zsh ───────────────────────────────────────────────────────────
install_zsh() {
  if command -v zsh &>/dev/null; then
    success "zsh already installed ($(zsh --version))"
    return
  fi
  info "Installing zsh..."
  if command -v apt-get &>/dev/null; then
    sudo apt-get update -q && sudo apt-get install -y zsh curl git
  elif command -v dnf &>/dev/null; then
    sudo dnf install -y zsh curl git
  elif command -v pacman &>/dev/null; then
    sudo pacman -Sy --noconfirm zsh curl git
  elif command -v brew &>/dev/null; then
    brew install zsh
  else
    die "No supported package manager found. Install zsh manually."
  fi
  success "zsh installed"
}

# ─── 2. Install oh-my-zsh ─────────────────────────────────────────────────────
install_omz() {
  if [[ -d "$HOME/.oh-my-zsh" ]]; then
    success "oh-my-zsh already installed"
    return
  fi
  info "Installing oh-my-zsh..."
  # RUNZSH=no prevents it from switching shells mid-script
  RUNZSH=no CHSH=no sh -c \
    "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)"
  success "oh-my-zsh installed"
}

# ─── 3. Clone external plugins ────────────────────────────────────────────────
clone_plugin() {
  local repo="$1" name="$2"
  local dest="${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}/plugins/$name"
  if [[ -d "$dest/.git" ]]; then
    info "Plugin '$name' already present — pulling latest..."
    git -C "$dest" pull --ff-only -q && success "$name up-to-date"
  else
    info "Cloning $name..."
    git clone --depth=1 "https://github.com/$repo.git" "$dest"
    success "$name cloned"
  fi
}

install_plugins() {
  clone_plugin "zsh-users/zsh-autosuggestions"     "zsh-autosuggestions"
  clone_plugin "zsh-users/zsh-syntax-highlighting" "zsh-syntax-highlighting"
  clone_plugin "marlonrichert/zsh-autocomplete"    "zsh-autocomplete"
  clone_plugin "agkozak/zsh-z"                     "zsh-z"
}

# ─── 4. Write .zshrc ──────────────────────────────────────────────────────────
write_zshrc() {
  local zshrc="$HOME/.zshrc"

  # Back up existing config once (don't overwrite an older backup)
  if [[ -f "$zshrc" ]] && [[ ! -f "${zshrc}.bak" ]]; then
    cp "$zshrc" "${zshrc}.bak"
    info "Backed up existing .zshrc → .zshrc.bak"
  fi

  info "Writing $zshrc..."
  cat > "$zshrc" <<'ZSHRC'
# ── oh-my-zsh ──────────────────────────────────────────────────────────────────
export ZSH="$HOME/.oh-my-zsh"

ZSH_THEME="robbyrussell"

# Plugins
# External: zsh-autosuggestions, zsh-syntax-highlighting, zsh-autocomplete, zsh-z
# Built-in: git, colored-man-pages, extract, sudo, history,
#           copypath, dirhistory, web-search, command-not-found
plugins=(
  git
  zsh-z
  zsh-autosuggestions
  zsh-autocomplete
  zsh-syntax-highlighting   # must be near last
  colored-man-pages
  extract
  sudo
  history
  copypath
  dirhistory
  web-search
  command-not-found
)

source "$ZSH/oh-my-zsh.sh"

# ── zsh-autosuggestions ────────────────────────────────────────────────────────
ZSH_AUTOSUGGEST_STRATEGY=(history completion)   # history first, then completion
ZSH_AUTOSUGGEST_BUFFER_MAX_SIZE=20              # don't suggest for very long lines
bindkey '^ ' autosuggest-accept                 # Ctrl+Space accepts suggestion

# ── zsh-autocomplete ───────────────────────────────────────────────────────────
zstyle ':autocomplete:*' min-input 1            # start completing after 1 char
zstyle ':autocomplete:*' delay 0.1              # seconds before showing menu
zstyle ':autocomplete:tab:*' insert-unambiguous yes
# Scroll the completion menu instead of filling the screen
zstyle ':autocomplete:*' list-lines 8

# ── History ────────────────────────────────────────────────────────────────────
HISTSIZE=50000
SAVEHIST=50000
HISTFILE="$HOME/.zsh_history"
setopt HIST_IGNORE_ALL_DUPS    # no duplicate entries
setopt HIST_IGNORE_SPACE       # lines starting with space are not saved
setopt SHARE_HISTORY           # share history across sessions
setopt HIST_VERIFY             # show command before executing from history

# ── Completion ─────────────────────────────────────────────────────────────────
setopt AUTO_MENU               # show completion menu on successive Tab
setopt COMPLETE_IN_WORD        # complete from both ends of a word
setopt ALWAYS_TO_END           # move cursor to end after completion
zstyle ':completion:*' menu select
zstyle ':completion:*' matcher-list 'm:{a-zA-Z}={A-Za-z}'  # case-insensitive

# ── Directory navigation ───────────────────────────────────────────────────────
setopt AUTO_CD                 # type a directory name to cd into it
setopt AUTO_PUSHD              # cd pushes old dir onto stack
setopt PUSHD_IGNORE_DUPS       # no duplicate dirs in stack
setopt PUSHD_SILENT            # don't print stack on pushd/popd

# ── Useful aliases ─────────────────────────────────────────────────────────────
alias ll='ls -lAhF --color=auto'
alias la='ls -A --color=auto'
alias ..='cd ..'
alias ...='cd ../..'
alias ....='cd ../../..'
alias grep='grep --color=auto'
alias df='df -h'
alias du='du -h'
alias free='free -h'
alias path='echo $PATH | tr ":" "\n"'

# ── Editor ─────────────────────────────────────────────────────────────────────
if command -v nvim &>/dev/null; then
  export EDITOR=nvim
elif command -v vim &>/dev/null; then
  export EDITOR=vim
else
  export EDITOR=nano
fi
ZSHRC

  success ".zshrc written"
}

# ─── 5. Set zsh as default shell ──────────────────────────────────────────────
set_default_shell() {
  local zsh_path
  zsh_path="$(command -v zsh)"

  if [[ "$SHELL" == "$zsh_path" ]]; then
    success "zsh is already the default shell"
    return
  fi

  # /etc/shells must list zsh for chsh to accept it
  if ! grep -qx "$zsh_path" /etc/shells 2>/dev/null; then
    info "Adding $zsh_path to /etc/shells..."
    echo "$zsh_path" | sudo tee -a /etc/shells > /dev/null
  fi

  info "Setting default shell to $zsh_path (you may be prompted for your password)..."
  chsh -s "$zsh_path"
  success "Default shell set to zsh — takes effect on next login"
}

# ─── Main ─────────────────────────────────────────────────────────────────────
main() {
  echo -e "\n${CYAN}=== zsh setup ===${NC}\n"
  install_zsh
  install_omz
  install_plugins
  write_zshrc
  set_default_shell
  echo -e "\n${GREEN}All done!${NC} Run:  source ~/.zshrc\n"
}

main "$@"
