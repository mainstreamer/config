# CLAUDE.md

epicli: one-command shell setup for Linux and macOS. Read
[docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) first; it is short.

## Rules

- Keep it simple. No install flags, no per-distro branches beyond `lib/packages.sh`.
- `deps/tools.conf` is the only tool list. Do not repeat it elsewhere.
- `install.sh` must work alone when piped from curl, and must end with an
  unconditional `main "$@"`.
- Scripts must run on macOS's bash 3.2: no associative arrays, no `mapfile`.
- Files in `shared/shared.d/` are sourced by both bash and zsh.
- Neovim stays out of this repo (separate `nvim-config` project).
- A new or renamed shortcut also needs its cheatsheet line in `shared/shared.d/help`.
- If you change what the installer downloads or writes, update docs/ARCHITECTURE.md.

## Check your work

```bash
make test                                    # shellcheck + unit tests, seconds
make test-integration DISTRO=debian:latest   # real install in Docker, minutes
```

Do not run `make install` or `make patch|minor|major|deploy` unless asked:
they change this machine or publish a release.
