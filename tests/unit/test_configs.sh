#!/usr/bin/env bash

test_changed_files_are_saved_before_replacing() {
    mkdir -p "$HOME/.config/mc" && echo "my own settings" > "$HOME/.config/mc/ini"
    install_configs
    cmp "$ROOT/settings/mc/ini" "$HOME/.config/mc/ini"
    [ -f "$HOME/.shared.d/themes/starship.toml" ]
    equals "my own settings" "$(cat "$HOME"/.epicli-backups/*/ini)"
}

test_own_shell_settings_are_kept() {
    PLATFORM=linux
    printf 'export MINE=1' > "$HOME/.zshrc"    # no newline at the end
    install_configs
    install_configs
    equals "export MINE=1" "$(sed -n 1p "$HOME/.zshrc")"
    equals 1 "$(grep -c '# epicli$' "$HOME/.zshrc")"
    equals 1 "$(grep -c '# epicli$' "$HOME/.bashrc")"
    echo "alias later=x" >> "$HOME/.zshrc"
    remove_configs
    equals "$(printf 'export MINE=1\nalias later=x')" "$(cat "$HOME/.zshrc")"
}

test_files_from_older_versions_are_left_alone() {
    printf 'for rc in ~/.shared.d/*; do . "$rc"; done\nexport MINE=1\n' > "$HOME/.zshrc"
    cp "$HOME/.zshrc" "$HOME/before"
    contains "$(install_configs 2>&1)" "5.0 or older"
    cmp "$HOME/before" "$HOME/.zshrc"
}

test_existing_profile_is_kept() {
    PLATFORM=linux
    echo mine > "$HOME/.profile"
    install_configs
    equals mine "$(cat "$HOME/.profile")"
    [ ! -e "$HOME/.bash_profile" ]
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
    [ ! -e "$HOME/.shared.d" ]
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
