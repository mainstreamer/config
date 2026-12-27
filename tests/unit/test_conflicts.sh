#!/usr/bin/env bash

LINE='[ -f ~/.shared.d/init/epicli.zsh ] && . ~/.shared.d/init/epicli.zsh  # epicli'

test_no_conflicts_prints_nothing() {
    printf '%s\n' "# alias gs=x" "alias mine=x" "export PATH=/x" "$LINE" > "$HOME/.zshrc"
    equals "" "$(report_conflicts zsh 2>&1)"
    equals "" "$(report_conflicts bash 2>&1)"    # no ~/.bashrc
}

test_shortcuts_above_the_line_are_listed() {
    printf '%s\n' "alias gs=x; alias mine=x" "has y && alias ll=x" "gd() { :; }" "$LINE" > "$HOME/.zshrc"
    contains "$(report_conflicts zsh 2>&1)" "both define: gd gs ll"
}

test_aliases_below_the_line_are_fine() {
    printf '%s\n' "$LINE" "alias gs=x" "alias gd=x" > "$HOME/.zshrc"
    equals "" "$(report_conflicts zsh 2>&1)"
}

test_function_named_like_an_alias_must_be_renamed() {
    printf '%s\n' "$LINE" "gs() { :; }" "function ll { :; }" > "$HOME/.zshrc"
    contains "$(report_conflicts zsh 2>&1)" "epicli alias: gs ll"
}
