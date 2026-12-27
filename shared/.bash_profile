# .bash_profile

# Get the aliases and functions
if [ -f ~/.bashrc ]; then
    . ~/.bashrc
fi

# Special handling for SSH sessions on Debian/Ubuntu
# These systems often don't create interactive shells for SSH.
# .bashrc is already sourced above — just force interactive behavior,
# don't re-source it (that would re-run the entire shared.d directory twice).
if [[ -n "$SSH_CONNECTION" ]] && [[ "$-" != *i* ]]; then
    export PS1='\$ '
fi

# User specific environment and startup programs
[ -f "$HOME/.cargo/env" ] && . "$HOME/.cargo/env"