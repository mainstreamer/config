#!/usr/bin/env bash
# Copies configuration files from shared/ and settings/ into $HOME,
# and hooks epicli into ~/.zshrc and ~/.bashrc.

# install_file <source> <target>: copy a file; if the target exists and
# differs, save it to ~/.epicli-backups/<timestamp>/ first.
install_file() {
    local source="$1" target="$2"
    if [ -e "$target" ] && ! cmp -s "$source" "$target"; then
        BACKUP_DIR="${BACKUP_DIR:-$BACKUPS_DIR/$(date +%Y%m%d-%H%M%S)}"
        mkdir -p "$BACKUP_DIR"
        cp "$target" "$BACKUP_DIR/"
        info "Saved your previous $target to $BACKUP_DIR"
    fi
    mkdir -p "$(dirname "$target")"
    rm -f "$target"
    cp "$source" "$target"
}

# The shells set up on this platform.
shells() {
    echo zsh
    [ "$PLATFORM" = macos ] || echo bash
}

# The one line epicli adds to ~/.zshrc and ~/.bashrc.
load_line() { echo "[ -f ~/.shared.d/init/epicli.$1 ] && . ~/.shared.d/init/epicli.$1  # epicli"; }

# ~/.zshrc and ~/.bashrc belong to the user: add the line once, change nothing else.
add_load_line() {
    local shell="$1" file="$HOME/.${1}rc"
    grep -qxF "$(load_line "$shell")" "$file" 2>/dev/null && return 0
    # epicli 5.0 and older replaced the whole file. That copy still loads ~/.shared.d itself.
    if grep -qF 'for rc in ~/.shared.d/*' "$file" 2>/dev/null; then
        warn "$file still holds the setup of epicli 5.0 or older. It works; to tidy it, see 'Coming from 5.0' in the README"
        return 0
    fi
    printf '\n%s\n' "$(load_line "$shell")" >> "$file"
    info "Added epicli to $file"
}

remove_load_line() {
    local shell="$1" file="$HOME/.${1}rc" rest
    grep -qxF "$(load_line "$shell")" "$file" 2>/dev/null || return 0
    rest="$(grep -vxF "$(load_line "$shell")" "$file" || true)"
    printf '%s\n' "$rest" > "$file"    # write in place: the file may be a symlink
}

install_shell_config() {
    local shell
    # ~/.shared.d belongs to epicli and is rebuilt on every install.
    rm -rf "$HOME/.shared.d"
    cp -r "$ROOT/shared/shared.d" "$HOME/.shared.d"
    cp -r "$ROOT/shared/init" "$ROOT/shared/themes" "$HOME/.shared.d/"

    for shell in $(shells); do
        add_load_line "$shell"
    done

    # Login shells read a profile, not ~/.bashrc. Make one only if there is none.
    if [ "$PLATFORM" = linux ] && [ ! -e "$HOME/.bash_profile" ] &&
       [ ! -e "$HOME/.bash_login" ] && [ ! -e "$HOME/.profile" ]; then
        echo '[ -f ~/.bashrc ] && . ~/.bashrc' > "$HOME/.bash_profile"
    fi

    # Hide the "Last login" line in new macOS terminal tabs.
    [ "$PLATFORM" = linux ] || touch "$HOME/.hushlogin"
}

# The `themes` command records its choice in ~/.config/starship-theme.
# Refresh that theme; never touch a starship.toml the user wrote themselves.
install_prompt_theme() {
    local target="$HOME/.config/starship.toml"
    local record="$HOME/.config/starship-theme"
    local themes="$ROOT/shared/themes" theme=""

    [ -f "$record" ] && theme="$(cat "$record")"
    [ -z "$theme" ] && [ -e "$target" ] && return 0

    mkdir -p "$HOME/.config"
    if [ -f "$themes/starship-$theme.toml" ]; then
        install_file "$themes/starship-$theme.toml" "$target"
    else
        install_file "$themes/starship.toml" "$target"
        echo default > "$record"
    fi
}

install_configs() {
    info "Installing configuration files"
    install_shell_config
    install_prompt_theme
    install_file "$ROOT/settings/mc/ini" "$HOME/.config/mc/ini"
}

remove_configs() {
    local shell
    for shell in $(shells); do
        remove_load_line "$shell"
    done
    rm -rf "$HOME/.shared.d"
    rm -f "$HOME/.config/starship.toml" "$HOME/.config/starship-theme" "$HOME/.config/mc/ini"
}
