# Archived: personal one-off shell scripts

These used to be installed automatically via `--local` mode (copied to
`~/.local.d` and sourced by `.bashrc`/`.zshrc`). They're personal,
machine-specific tools — not something every install of this repo needs —
so they're kept here as plain scripts instead of wired into the live
install. Nothing in this folder is sourced automatically by anything.

## How to use one

Each file defines one or more shell functions and nothing else at load
time (no side effects just from sourcing it). To enable one, add a line
like this to your `.bashrc` / `.zshrc`:

```bash
source /path/to/this/repo/archive/local-scripts/cleanup
```

Or copy the function body directly into your shell config if you don't
want to keep this repo around as a dependency.

## What each one does, and what it needs

- **`cleanup [days]`** — moves media files (video/image, >512KB) modified
  in the last N days (default 1) into `~/Documents/Cleanup/YYYY-MM-DD/`,
  bucketed by file creation date. Fully standalone: no other script, no
  external tool beyond coreutils (`find`, `stat`, `date`). POSIX `sh`
  compatible.

- **`key <insert[-w]|remove|stat|path>`** — mounts/unmounts a USB drive
  labeled `kstor` at `/mnt/kstor` (read-only by default, `-w` for
  read-write), used as a physical key for the `enc` function below.
  Standalone: needs `sudo`, `mount`/`umount`, `lsblk`. No dependency on
  other files in this folder, but its mount point (`/mnt/kstor/pkey`) is
  what `enc` expects to find.

- **`enc [-d] [-o output_path] filepath`** — encrypts/decrypts a file
  with `openssl enc -aes-256-ecb`, keyed by the contents of
  `/mnt/kstor/pkey`. Standalone to source (defines its own
  `clean_and_exit` helper, no calls into other files here), but **only
  works once something has mounted a key file at that hardcoded path** —
  normally `key insert` from this same folder. If you reuse `enc`
  elsewhere, either bring `key` along or point `KEY_FILE`/the mount path
  at wherever your key actually lives.

- **`hidevpn [-d] [-c encrypted.conf]`** — connects to OpenVPN using a
  config file that's encrypted with `enc`; decrypts it into a named pipe
  and runs `openvpn --config` against the pipe so the plaintext config
  never touches disk. **Not standalone** — it calls `enc` directly, so
  you must source `enc` (and have `key` mounted) alongside it. Also
  needs `openvpn` and `sudo`.

- **`rec` / `rec_fast` / `rec_sbs` / `recd`** — ffmpeg one-liners that
  composite a webcam feed with a screen/stream capture from `/dev/video0`
  (nvenc-encoded, a few quality/layout presets: stacked, fast, side-by-side,
  raw). Standalone: needs `ffmpeg` and an NVIDIA GPU (`h264_nvenc`) plus a
  V4L2 webcam device. Machine-specific by nature (device path, GPU
  encoder) — treat as a starting template rather than portable as-is.

- **`unglitch`** (`fix_screen` / alias `fix01`) — restarts GDM via
  `sudo systemctl restart gdm`, a one-line fix for a glitched Linux
  desktop session. Standalone, GNOME/systemd-specific.

## Dependency summary

```
cleanup   — standalone
key       — standalone (sets up what enc needs)
enc       — standalone to source, but needs key's mount at runtime
hidevpn   — depends on enc (calls it directly) → source both
rec       — standalone
unglitch  — standalone
```
