# Ways to install epicli

| Way | Command | Files come from | Best for |
|---|---|---|---|
| Script | `curl -fsSL https://tldr.icu/i \| bash` | tldr.icu | Most machines |
| Homebrew | `brew install mainstreamer/epicli/epicli && epicli` | GitHub release | If you already use Homebrew |
| Git checkout | `git clone` + `./install.sh` | GitHub repository | Trying or changing the code |

All three end in the same step, `epicli install`, and give the same result. That step
installs Homebrew if it is missing, then the tools, apps and config files.
Pick one way per machine.

## Script

```bash
curl -fsSL https://tldr.icu/i | bash
```

- Downloads the release archive, checks its signature and unpacks it to `~/.epicli`.
- Needs `curl` and OpenSSL 3. The OpenSSL that comes with macOS may be too old; the
  script then stops and suggests Homebrew.
- Update: `epicli update`
- Remove: `epicli uninstall`

## Homebrew

```bash
brew install mainstreamer/epicli/epicli
epicli
```

- The first command only fetches epicli. The second one does the setup.
- Homebrew checks the download against the SHA-256 in the formula.
- Update: `epicli update`, or `brew upgrade epicli` and then `epicli`
- Remove: `epicli uninstall`, then `brew uninstall epicli`

## Git checkout

```bash
git clone https://github.com/mainstreamer/config.git
cd config
./install.sh
```

- Uses the files in the checkout, including your own changes. Nothing is downloaded
  from tldr.icu and no signature is checked.
- Keep the folder: the `epicli` command runs from it.
- Update: `git pull && ./install.sh`. `epicli update` would switch this machine to the
  released version in `~/.epicli`.
- Remove: `epicli uninstall`, then delete the folder.

## What about raw GitHub?

`install.sh` can also be piped from raw.githubusercontent.com, but it is not a separate
way to install: the script still downloads the release from tldr.icu. If tldr.icu is
down, use Homebrew or a git checkout.

How releases reach these places: [DEPLOY.md](DEPLOY.md).
