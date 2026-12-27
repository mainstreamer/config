# Releasing epicli

One command publishes to both places users install from:

| Channel | Serves | Published by |
|---|---|---|
| tldr.icu | `curl ... \| bash` and `epicli update` | your machine (`make deploy`) |
| GitHub release + Homebrew formula | `brew install` and `brew upgrade` | GitHub Actions, when a tag is pushed |

A git checkout needs no release. For the user's side see [DISTRIBUTION.md](DISTRIBUTION.md).

## Release

On an up-to-date `master` with everything committed and CI green:

```bash
make patch      # or: make minor, make major
```

`scripts/release.sh` then does this:

```
your machine     1. write the new version to `latest`, commit, tag vX.Y.Z
                 2. make deploy: pack the archive, sign it, upload to tldr.icu
                 3. push the commit and the tag
                      |
GitHub Actions   4. build epicli-X.Y.Z.tar.gz and create the GitHub release
                 5. put its address and SHA-256 in Formula/epicli.rb
                    in mainstreamer/homebrew-epicli
```

tldr.icu is live after step 2, Homebrew a minute or so after step 3. The workflow does
not wait for the tests, so check CI before you release.

`make deploy` alone uploads the current version to tldr.icu and nothing else.

## Check it

```bash
curl -fsSL https://tldr.icu/latest
gh release list --repo mainstreamer/config --limit 1
brew update && brew info mainstreamer/epicli/epicli
```

All three should show the new version.

## If something goes wrong

- **Upload failed:** the commit and tag exist only on your machine. Fix the cause, then
  `make deploy && git push && git push origin vX.Y.Z`.
- **The GitHub workflow failed:** tldr.icu has the new version, Homebrew the old one.
  Re-run the failed job on GitHub. If the release was already created, delete it first
  (`gh release delete vX.Y.Z`, which keeps the tag).
- **The release is bad:** fix it and run `make patch`. This repairs both channels.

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

`i.sig` is only used by epicli 4.0 and older, when they update.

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
