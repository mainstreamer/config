# epicli's zsh setup, loaded by one line in ~/.zshrc.
# Your own settings belong in ~/.zshrc: this file is replaced on every update.

# Homebrew completions
if type brew &>/dev/null; then
    FPATH="$(brew --prefix)/share/zsh/site-functions:$(brew --prefix)/share/zsh-completions:$FPATH"
fi

autoload -Uz compinit && compinit
autoload -Uz promptinit && promptinit

export SHELL_TYPE="zsh"

# FZF
[ -f ~/.fzf.zsh ] && source ~/.fzf.zsh

# Load everything in ~/.shared.d (00-paths first)
for rc in ~/.shared.d/*; do
    [ -f "$rc" ] && . "$rc"
done
unset rc

# Starship prompt
if command -v starship &>/dev/null; then
    eval "$(starship init zsh)"
fi
