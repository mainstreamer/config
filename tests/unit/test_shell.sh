#!/usr/bin/env bash
# The installed shell config loads cleanly, and the shortcuts exist.

test_bash_loads_all_shortcuts() {
    PLATFORM=linux
    install_configs >/dev/null
    local output
    output="$(bash -ic '
        for name in extract ports sha b64 dec info githelp themes dsh gd; do
            type -t "$name" >/dev/null || echo "missing: $name"
        done' 2>&1)"
    lacks "$output" "missing:"
    lacks "$output" "error"
}

test_every_info_topic_has_a_cheatsheet() {
    local topics topic
    topics="$(sed -nE "s/.*printf '%s.n' ([a-z ]+) \|.*/\1/p" "$ROOT/shared/shared.d/help")"
    [ -n "$topics" ]
    source "$ROOT/shared/shared.d/help"
    for topic in $topics; do
        [ -n "$("${topic}help")" ]
    done
}

# An alias with the name of an epicli function must not break loading.
test_own_aliases_do_not_break_loading() {
    PLATFORM=linux
    local shell output
    for shell in bash zsh; do
        has "$shell" || continue
        echo "alias gd='echo mine'; alias extract='echo mine'" > "$HOME/.${shell}rc"
        install_configs >/dev/null
        echo "alias gs='echo later'" >> "$HOME/.${shell}rc"
        output="$("$shell" -ic 'alias gs; typeset -f gdh themes >/dev/null && echo loaded' 2>&1)"
        contains "$output" "echo later"
        lacks "$output" "error"
        contains "$output" "loaded"
    done
}
