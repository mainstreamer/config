#!/usr/bin/env bash
# Finds shortcuts that both the user's ~/.zshrc or ~/.bashrc and epicli define.
# It only reads the file's text: names from plugins or other sourced files are not seen.

# Names defined in the shell code on stdin, one per line. Finding none is not an error.
alias_names() {
    sed -E 's/(^|[[:space:]])#.*//' |
        grep -oE '(^|[[:space:];&])alias +(-[a-z]+ +)*[^ =]+=' |
        sed -E 's/.*alias +(-[a-z]+ +)*//; s/=$//' | sort -u || true
}
function_names() {
    grep -oE '^[[:space:]]*(function +[A-Za-z0-9_-]+|[A-Za-z0-9_-]+ *\(\))' |
        sed -E 's/^[[:space:]]*(function +)?//; s/ *\(\)$//' | sort -u || true
}

# in_both <list> <list>: the names in both lists, on one line.
in_both() { comm -12 <(echo "$1") <(echo "$2") | grep . | paste -sd ' ' - || true; }

report_conflicts() {
    local shell="$1" file="$HOME/.${1}rc"
    local epicli_aliases epicli_all above own_functions hidden broken
    [ -f "$file" ] || return 0

    epicli_aliases="$(cat "$ROOT"/shared/shared.d/* | alias_names)"
    epicli_all="$( (echo "$epicli_aliases"; cat "$ROOT"/shared/shared.d/* | function_names) | sort -u)"

    # Everything before the line that loads epicli. Below it, the user's aliases win.
    above="$(sed '/\.shared\.d\//,$d' "$file")"
    own_functions="$(function_names < "$file")"

    # A function never works next to an alias of the same name, wherever it is.
    broken="$(in_both "$own_functions" "$epicli_aliases")"
    hidden="$( (alias_names <<< "$above"; function_names <<< "$above") | sort -u)"
    hidden="$(comm -23 <(echo "$hidden") <(tr ' ' '\n' <<< "$broken" | sort -u))"
    hidden="$(in_both "$hidden" "$epicli_all")"

    if [ -n "$hidden" ]; then
        warn "$file and epicli both define: $hidden"
        echo "  Rename yours, or move the epicli line above them so yours win."
    fi
    if [ -n "$broken" ]; then
        warn "$file has functions with the name of an epicli alias: $broken"
        echo "  Rename these: a function and an alias cannot share a name."
    fi
}
