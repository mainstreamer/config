# How epicli works

## Files

```
install.sh        Gets the files onto the machine, then runs `epicli install`
epicli            The command line: maps each command to a function
latest            The version number
lib/
  common.sh       Paths, messages, small helpers
  commands.sh     One function per command (install, status, check, update, ...)
  packages.sh     Homebrew, tools and desktop apps
  configs.sh      Copies config files into $HOME
deps/
  tools.conf      Command-line tools (the only list)
  apps.conf       Desktop apps per platform
shared/
  .bashrc .zshrc .profile .bash_profile
  shared.d/       Shell shortcuts, one file per topic
  themes/         Prompt themes and the picker's preview script
settings/         Midnight Commander, guake and iTerm2 settings
tests/            Unit tests and the real-install test
archive/          Old personal scripts, not installed
```

## Install, step by step

`install.sh`

1. If it is part of a checkout, use that. Otherwise download `master.tar.gz` and
   `master.tar.gz.sig` from tldr.icu, check the signature against the key inside
   the script, and unpack to `~/.epicli`. A bad signature stops the install. The
   replaced version is kept in `~/.epicli-backups/previous-release`.
2. Run `epicli install`.

`epicli install` (`cmd_install`)

1. Install Homebrew if missing, and with dnf/apt/pacman the compiler it needs.
2. `brew install` the tools whose command is missing.
3. Install missing desktop apps. Failures only warn.
4. Copy the config files. A file that differs is first saved to
   `~/.epicli-backups/<timestamp>/`. `~/.shared.d` is rebuilt completely.
5. Write `~/.local/bin/epicli`, a two-line launcher (not with Homebrew, which has its own).
6. Write the version and date to `~/.epicli-version`.

`epicli update` runs the installed `install.sh update`, which repeats all of this
with a fresh download. With Homebrew it runs `brew upgrade epicli` instead.

## Network access

| Address | Why |
|---|---|
| tldr.icu | Version check, release archive and signature |
| raw.githubusercontent.com/Homebrew | Homebrew's installer |
| Homebrew and distro mirrors | Packages |

## Shell startup

`.bashrc` and `.zshrc` source every file in `~/.shared.d`, in name order. `00-paths`
is first because the others check which tools exist.

## Common changes

- **Add a tool:** one line in `deps/tools.conf`.
- **Add a shortcut:** the matching file in `shared/shared.d/`, plus its line in `help`.
- **Add a theme:** `shared/themes/starship-<name>.toml`.
- **Add a distro:** its package manager in `lib/packages.sh`, in
  `install_homebrew_prerequisites` and `install_apps`.
