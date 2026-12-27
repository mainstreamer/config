#!/usr/bin/env bash

test_changed_files_are_saved_before_replacing() {
    PLATFORM=linux
    echo "my own settings" > "$HOME/.bashrc"
    install_configs
    cmp "$ROOT/shared/.bashrc" "$HOME/.bashrc"
    [ -f "$HOME/.shared.d/aliases" ]
    [ -f "$HOME/.shared.d/themes/starship.toml" ]
    [ -f "$HOME/.config/mc/ini" ]
    equals "my own settings" "$(cat "$HOME"/.epicli-backups/*/.bashrc)"
}

test_unchanged_configs_make_no_backup() {
    install_configs
    install_configs
    [ ! -e "$HOME/.epicli-backups" ]
}

test_neovim_config_is_never_touched() {
    PLATFORM=linux
    mkdir -p "$HOME/.config/nvim" && echo mine > "$HOME/.config/nvim/init.lua"
    install_configs
    remove_configs
    equals "mine" "$(cat "$HOME/.config/nvim/init.lua")"
    [ ! -e "$HOME/.bashrc" ]
}

test_first_install_uses_default_theme() {
    install_prompt_theme
    cmp "$ROOT/shared/themes/starship.toml" "$HOME/.config/starship.toml"
    equals "default" "$(cat "$HOME/.config/starship-theme")"
}

test_chosen_theme_is_kept() {
    mkdir "$HOME/.config" && echo nord > "$HOME/.config/starship-theme"
    install_prompt_theme
    cmp "$ROOT/shared/themes/starship-nord.toml" "$HOME/.config/starship.toml"
}

test_custom_prompt_is_left_alone() {
    mkdir "$HOME/.config" && echo custom > "$HOME/.config/starship.toml"
    install_prompt_theme
    equals "custom" "$(cat "$HOME/.config/starship.toml")"
}
