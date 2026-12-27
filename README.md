# epicli

One-command shell setup for Linux and macOS: command-line tools, shell
shortcuts, fuzzy search keys and a themed prompt.

Works on Fedora, Debian, Ubuntu, Pop!_OS, Arch and macOS, in bash and zsh.

## Install

```bash
curl -fsSL https://tldr.icu/i | bash
```

or with Homebrew (the second command does the setup):

```bash
brew install mainstreamer/epicli/epicli
epicli
```

All options are compared in [docs/DISTRIBUTION.md](docs/DISTRIBUTION.md).

Then open a new terminal. You may be asked for your password: Homebrew's own
installer and the desktop app (guake) need sudo.

## Use

| Command | What it does |
|---|---|
| `epicli status` | Version and installed components |
| `epicli check` | Is there a newer version? |
| `epicli update` | Update |
| `epicli install` | Re-apply the setup: installs missing tools, restores configs |
| `epicli uninstall` | Remove epicli and its config files |
| `epicli help` | All of the above plus the main shortcuts |

In the shell, `info` opens every cheatsheet. Good ones to start with are
`githelp`, `dockerhelp` and `keyshelp`. `themes` switches the prompt.

## What it changes

- Installs [these tools](deps/tools.conf) with Homebrew, skipping any you already have,
  and [these apps](deps/apps.conf).
- Adds one line to `~/.zshrc` (and on Linux `~/.bashrc`) that loads epicli from
  `~/.shared.d`. The rest of those files is yours and is never changed.
- Replaces `~/.shared.d` and the Midnight Commander config. A replaced Midnight
  Commander config is saved in `~/.epicli-backups/` first; `~/.shared.d` is not.
- Sets the starship prompt, unless you have your own `~/.config/starship.toml`.

Uninstalling removes that line and keeps Homebrew, the tools and your backups.

## Your own settings

Put aliases, `PATH` entries and anything else in `~/.zshrc` or `~/.bashrc`, below the
epicli line so they win over epicli's. Do not put files in `~/.shared.d`: every
update rebuilds it.

If you and epicli use the same name for a shortcut, `epicli install` and
`epicli update` list it. Either rename yours, or move the epicli line above your
shortcuts, once: updates never move it back. A function of yours with the name of an
epicli alias must be renamed. Shortcuts that come from plugins are not checked.

## Coming from 5.0 or older

Those versions replaced the whole `~/.zshrc` and `~/.bashrc`. epicli leaves such files
alone and they keep working. To tidy one, delete everything except your own lines
and run `epicli install`, which adds the epicli line.

## Neovim

epicli does not install or configure Neovim. That setup lives in its own
project, `nvim-config`. If Neovim is installed, epicli uses it as `$EDITOR`
unless you set another one.

## Develop

`make` lists the tasks. See [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) for how it
works and [docs/DEPLOY.md](docs/DEPLOY.md) for publishing.
