#!/usr/bin/env bash
# One function per epicli command.

# Bare `epicli`: finish the setup if this version was never applied
# (first run after `brew install` or `brew upgrade`), otherwise show status.
cmd_default() {
    if [ "$(installed_version)" = "$VERSION" ]; then
        cmd_status
    else
        cmd_install
    fi
}

cmd_install() {
    local shell
    info "Installing epicli $VERSION"
    install_homebrew
    install_tools
    install_apps
    install_configs
    install_launcher
    printf '%s\n%s\n' "$VERSION" "$(date +%Y-%m-%d)" > "$VERSION_FILE"
    # Left behind by epicli 4.0 and older.
    rm -rf "$HOME/.epicli-manifest" "$HOME/.local/share/epicli/help"

    echo
    for shell in $(shells); do
        report_conflicts "$shell"
    done
    info "Done. Open a new terminal, then try: epicli help"
}

# ~/.local/bin/epicli just runs $ROOT/epicli. Homebrew provides its own launcher.
install_launcher() {
    if via_homebrew; then
        rm -f "$LAUNCHER"
        return 0
    fi
    mkdir -p "$(dirname "$LAUNCHER")"
    printf '#!/usr/bin/env bash\nexec bash "%s/epicli" "$@"\n' "$ROOT" > "$LAUNCHER"
    chmod +x "$LAUNCHER"
}

cmd_status() {
    print_version
    echo
    print_components
}

print_version() {
    local version theme="custom"
    version="$(installed_version)"
    [ -f "$HOME/.config/starship-theme" ] && theme="$(cat "$HOME/.config/starship-theme")"

    if [ -n "$version" ]; then
        echo "epicli $version (installed $(installed_date), $PLATFORM)"
        [ "$version" = "$VERSION" ] || echo "  Version $VERSION is ready, apply it with: epicli install"
    else
        echo "epicli $VERSION (not set up yet, run: epicli install)"
    fi
    echo "  Files:  $ROOT"
    echo "  Prompt: $theme theme"
}

print_components() {
    local command description mark app _
    load_homebrew || true
    echo "Components (✓ installed, ✗ missing):"
    while read -r _ command description; do
        if has "$command"; then mark="✓"; else mark="✗"; fi
        printf '  %s %-10s %s\n' "$mark" "$command" "$description"
    done < <(list_tools)
    if [ "$PLATFORM" = linux ]; then
        for app in $(list_apps linux); do
            if has "$app"; then mark="✓"; else mark="✗"; fi
            printf '  %s %-10s %s\n' "$mark" "$app" "Desktop app"
        done
    fi
}

cmd_check() {
    local installed latest
    installed="$(installed_version)"
    latest="$(latest_version)"
    [ -n "$latest" ] || die "could not reach $BASE_URL"

    echo "Installed: ${installed:-none}"
    echo "Latest:    $latest"
    if [ "$installed" = "$latest" ]; then
        echo "You are up to date."
    else
        echo "Update with: epicli update"
    fi
}

cmd_update() {
    local latest
    if via_homebrew; then
        brew update
        brew upgrade epicli
        exec "$(brew --prefix)/bin/epicli" install
    fi

    latest="$(latest_version)"
    [ -n "$latest" ] || die "could not reach $BASE_URL"
    if [ "$latest" = "$(installed_version)" ]; then
        echo "Already up to date ($latest)."
        return 0
    fi
    info "Updating to $latest"
    exec bash "$ROOT/install.sh" update
}

cmd_uninstall() {
    local answer=""
    echo "This removes epicli, its line in ~/.zshrc and ~/.bashrc, ~/.shared.d,"
    echo "and the prompt and Midnight Commander configs."
    echo "Everything else in those two files, Homebrew, the tools and ~/.epicli-backups are kept."
    read -r -p "Continue? [y/N] " answer || true
    case "$answer" in y|Y) ;; *) echo "Cancelled."; return 0 ;; esac

    remove_configs
    rm -f "$LAUNCHER" "$VERSION_FILE"
    rm -rf "$EPICLI_DIR"

    echo "epicli is removed. Files it replaced earlier are in $BACKUPS_DIR"
    if via_homebrew; then echo "Finish with: brew uninstall epicli"; fi
}

cmd_help() {
    cat <<'TEXT'
epicli - one-command shell setup for Linux and macOS
Installs command-line tools, shell shortcuts and a prompt, and keeps them updated.

TEXT
    print_version
    cat <<'TEXT'

Commands:
  epicli status      Version and installed components
  epicli check       Is there a newer version?
  epicli update      Update to the latest version
  epicli install     Re-apply the setup (repairs missing tools or configs)
  epicli uninstall   Remove epicli and its config files
  epicli help        This page

In your shell:
  info               Browse all cheatsheets (git, docker, network, keys, ...)
  githelp            Git shortcuts          dockerhelp   Docker shortcuts
  keyshelp           Keyboard shortcuts     nethelp      Network helpers
  themes [name]      Change the prompt theme
  Ctrl+R / Ctrl+T    Search history / files
  Alt+C / Alt+O      Jump to a folder / open a file

Your own aliases and settings go in ~/.zshrc or ~/.bashrc, below the epicli line.

TEXT
    print_components
}
