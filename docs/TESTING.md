# Testing

| Command | What it does | Time |
|---|---|---|
| `make test` | shellcheck and unit tests | seconds |
| `make test-integration DISTRO=fedora:latest` | real install in a Docker container | minutes |

GitHub Actions runs both on pull requests and on pushes to `master`, with the integration test on Fedora, Debian,
Ubuntu, Arch and macOS.

**Unit tests** are functions named `test_*` in `tests/unit/test_*.sh`. Each runs in its
own shell with an empty `$HOME` and passes if it returns 0. New ones are picked up
automatically. They install nothing and use no network.

**The integration test** installs into a clean system and fails if `epicli status`
reports a missing tool.
