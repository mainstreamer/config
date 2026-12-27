# .zshrc - macOS entry point
# Sources shared scripts from ~/.shared.d/ (common PATH/env setup lives
# in shared.d/00-paths, shared between bash and zsh)

# Homebrew completions
if type brew &>/dev/null; then
    FPATH="$(brew --prefix)/share/zsh/site-functions:$(brew --prefix)/share/zsh-completions:$FPATH"
fi

autoload -Uz compinit && compinit
autoload -Uz promptinit && promptinit

# Environment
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
