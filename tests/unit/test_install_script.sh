#!/usr/bin/env bash
# install.sh end to end, against a fake signed release served from file://

make_release() {
    release="$HOME/release"
    mkdir -p "$release/src/pkg"
    echo 'echo "RAN $1 from $0"' > "$release/src/pkg/epicli"
    tar -czf "$release/master.tar.gz" -C "$release/src" pkg

    openssl genpkey -algorithm ed25519 -out "$release/key.pem" 2>/dev/null
    openssl pkeyutl -sign -inkey "$release/key.pem" -rawin \
        -in "$release/master.tar.gz" -out "$release/master.tar.gz.sig"

    # install.sh with the test key in place of the real one
    awk -v key="$(openssl pkey -in "$release/key.pem" -pubout | sed -n 2p)" '
        previous ~ /BEGIN PUBLIC KEY/ { $0 = key } { print; previous = $0 }
    ' "$ROOT/install.sh" > "$release/install.sh"
    export DOTFILES_URL="file://$release"
}

test_piped_install_runs() {
    make_release
    contains "$(bash < "$release/install.sh")" "RAN install from $HOME/.epicli/epicli"
}

test_tampered_archive_is_rejected() {
    make_release
    echo extra >> "$release/master.tar.gz"
    local output
    output="$(bash < "$release/install.sh" 2>&1)" && return 1
    contains "$output" "signature check FAILED"
    [ ! -e "$HOME/.epicli" ]
}

test_update_keeps_previous_release() {
    make_release
    mkdir "$HOME/.epicli" && touch "$HOME/.epicli/old"
    bash "$release/install.sh" update
    [ -f "$HOME/.epicli/epicli" ]
    [ -f "$HOME/.epicli-backups/previous-release/old" ]
}
