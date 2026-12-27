#!/usr/bin/env bash
# Installs software: Homebrew, the tools in deps/tools.conf, the apps in deps/apps.conf.

# Print deps/tools.conf without comments and blank lines.
list_tools() { grep -Ev '^[[:space:]]*(#|$)' "$ROOT/deps/tools.conf"; }

# Print the entries of one [section] of deps/apps.conf.
list_apps() {
    awk -v want="[$1]" '
        /^[[:space:]]*(#|$)/ { next }
        /^\[/                { active = ($1 == want); next }
        active               { print $1 }
    ' "$ROOT/deps/apps.conf"
}

# Put an installed Homebrew on PATH. Fails if there is none.
load_homebrew() {
    local brew
    has brew && return 0
    for brew in /home/linuxbrew/.linuxbrew/bin/brew /opt/homebrew/bin/brew /usr/local/bin/brew; do
        if [ -x "$brew" ]; then
            eval "$("$brew" shellenv)"
            return 0
        fi
    done
    return 1
}

# Homebrew needs git, curl and a compiler. macOS gets them from Homebrew's own installer.
install_homebrew_prerequisites() {
    [ "$PLATFORM" = linux ] || return 0
    has git && has gcc && has make && has curl && return 0

    info "Installing what Homebrew needs (asks for sudo)"
    if   has dnf;     then sudo dnf install -y git gcc gcc-c++ make curl
    elif has apt-get; then sudo apt-get update && sudo apt-get install -y git build-essential curl
    elif has pacman;  then sudo pacman -Sy --needed --noconfirm base-devel git curl
    else die "please install git, gcc, make and curl, then run this again"
    fi
}

install_homebrew() {
    load_homebrew && return 0
    [ "$(id -u)" -ne 0 ] || die "Homebrew cannot be installed as root; run this as a normal user"
    install_homebrew_prerequisites

    info "Installing Homebrew"
    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
    load_homebrew || die "Homebrew installation failed"
}

# Install only the tools whose command is missing.
install_tools() {
    local formula command _ missing=()
    while read -r formula command _; do
        has "$command" || missing+=("$formula")
    done < <(list_tools)

    if [ ${#missing[@]} -eq 0 ]; then
        info "All tools are already installed"
        return 0
    fi
    info "Installing tools: ${missing[*]}"
    brew install "${missing[@]}" </dev/null || die "some tools failed to install (see above)"
}

# Desktop apps are optional: a failure is reported but does not stop the install.
install_apps() {
    local app
    for app in $(list_apps "$PLATFORM"); do
        has "$app" && continue
        info "Installing app: $app"
        if   [ "$PLATFORM" = macos ]; then brew install --cask "$app"
        elif has dnf;     then sudo dnf install -y "$app"
        elif has apt-get; then sudo apt-get install -y "$app"
        elif has pacman;  then sudo pacman -S --needed --noconfirm "$app"
        else false
        fi || warn "could not install $app, skipping"
    done
}
