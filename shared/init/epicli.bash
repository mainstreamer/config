# epicli's bash setup, loaded by one line in ~/.bashrc.
# Your own settings belong in ~/.bashrc: this file is replaced on every update.

# Fix TERM for starship and other tools (common issue in some terminals)
if [ "$TERM" = "dumb" ] || [ -z "$TERM" ]; then
    export TERM=xterm-256color
fi

export PATH="$HOME/.npm-global/bin:$PATH"

export SHELL_TYPE="bash"

# Bash history (infinite, deduplicated, shared across sessions)
shopt -s histappend
export HISTSIZE=100000
export HISTFILESIZE=100000
export HISTCONTROL=ignoreboth
export HISTTIMEFORMAT="%F %T  "
PROMPT_COMMAND="history -a${PROMPT_COMMAND:+;$PROMPT_COMMAND}"

# Bash completion
[ -f /etc/bash_completion ] && . /etc/bash_completion

# Readline settings (interactive shells only)
if [[ $- == *i* ]]; then
    bind 'set colored-stats on'
    bind 'set colored-completion-prefix on'
    bind 'set menu-complete-display-prefix on'
    bind 'set visible-stats on'
    bind 'set mark-symlinked-directories on'
fi

# Load everything in ~/.shared.d (00-paths first)
for rc in ~/.shared.d/*; do
    [ -f "$rc" ] && . "$rc"
done
unset rc

# Starship prompt
if command -v starship &>/dev/null; then
    eval "$(starship init bash)"
fi
