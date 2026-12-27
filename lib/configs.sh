#!/usr/bin/env bash
# Copies configuration files from shared/ and settings/ into $HOME.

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

# Shell startup files managed on this platform.
shell_files() {
    echo .zshrc .profile
    [ "$PLATFORM" = macos ] || echo .bashrc .bash_profile
}

install_shell_config() {
    local file
    for file in $(shell_files); do
        install_file "$ROOT/shared/$file" "$HOME/$file"
    done

    # ~/.shared.d belongs to epicli and is rebuilt on every install.
    rm -rf "$HOME/.shared.d"
    cp -r "$ROOT/shared/shared.d" "$HOME/.shared.d"
    cp -r "$ROOT/shared/themes" "$HOME/.shared.d/themes"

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
    local file
    for file in $(shell_files); do
        rm -f "${HOME:?}/$file"
    done
    rm -rf "$HOME/.shared.d"
    rm -f "$HOME/.config/starship.toml" "$HOME/.config/starship-theme" "$HOME/.config/mc/ini"
}
