# Omarchy environment (OMARCHY_PATH + PATH), needed even for non-interactive shells
[[ -r /usr/share/omarchy/default/bash/env-bootstrap ]] && source /usr/share/omarchy/default/bash/env-bootstrap

# If not running interactively, don't do anything else (leave this above the rc source)
[[ $- != *i* ]] && return

# All the default Omarchy aliases and functions
# (don't mess with these directly, just overwrite them here!)
source "$OMARCHY_PATH/default/bash/rc"

# Add your own exports, aliases, and functions here.
#
# Make an alias for invoking commands you use constantly
# alias p='python'
if [ -f ~/.aliases ]; then
    source ~/.aliases
fi
if [ -f "$HOME/.config/env/secrets.env" ]; then
  source "$HOME/.config/env/secrets.env"
fi

set -o vi
bind 'set enable-bracketed-paste on'
# Paste markers also work when the prompt is in vi command mode (else ESC[200~ is run as vi commands and leaks as [200~)
bind -m vi-command '"\e[200~": bracketed-paste-begin'
export EDITOR="nvim"
export VISUAL="nvim"
export PATH="$HOME/.local/bin:$HOME/bin:$PATH"

alias pbcopy="wl-copy"
alias pbpaste="wl-paste"
alias oc="opencode"

rcopy() {
  printf "\033]52;c;%s\a" "$(base64 | tr -d '\n')"
}

# ble.sh — syntax highlighting, autosuggestions, and enhanced line editing
# (replaces bash readline; handles vi mode, bracketed paste, tab completion itself)
# [[ $- == *i* ]] && source /usr/share/blesh/ble.sh

[ -f ~/.config/dev-managers.sh ] && . ~/.config/dev-managers.sh
