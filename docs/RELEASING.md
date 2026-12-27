# Releasing

Commit your changes, then:

```bash
make test
make patch      # or: make minor, make major
```

This runs `scripts/release.sh`: bump `latest`, commit, tag, upload to tldr.icu, push.
The pushed tag makes GitHub Actions create the GitHub release and update the Homebrew
formula in `mainstreamer/homebrew-epicli`.

`make deploy` only uploads the current version.

## Check a release

```bash
curl -fsSL https://tldr.icu/latest
gh release list --repo mainstreamer/config
brew update && brew info mainstreamer/epicli/epicli
```

## Needed once

- **Signing key** in `~/.epicli-signing.pem`. Never commit it.
- **SSH access** to the server as `root@do` (change with `SSH_HOST=`).
- **GitHub secret** `HOMEBREW_TAP_TOKEN` in `mainstreamer/config`: a fine-grained token
  with Contents read/write on `mainstreamer/homebrew-epicli`.

## Files on the server

| Address | File |
|---|---|
| `/i`, `/i.sig` | `install.sh` and its signature |
| `/master.tar.gz`, `/master.tar.gz.sig` | release archive and its signature |
| `/latest` | version number |

`install.sh.sig` is only used by epicli 4.0 and older, when they update.

## Signing

Installs check the archive with the public key inside `install.sh`. This protects against
a changed archive. It cannot protect a first `curl | bash` if the server itself is taken
over, because `install.sh` comes from there too. Updates are safer: they use the key
already on the machine.

To replace the key:

```bash
openssl genpkey -algorithm ed25519 -out ~/.epicli-signing.pem
chmod 600 ~/.epicli-signing.pem
openssl pkey -in ~/.epicli-signing.pem -pubout   # paste into install.sh
```

Installed copies trust the old key, so users must run the curl install again.
