# Build Documentation

This document describes how to build the Aaykra ISO, both in GitHub Actions CI and
locally in a privileged `debian:trixie` container.

## Prerequisites

- **Base OS**: Debian 13 (trixie) — the build script refuses to run on any other
  distribution or version.
- **Privileges**: Root (required by `live-build` for chroot operations).
- **Disk space**: ~10 GiB free for the build tree and temporary files.
- **Network**: Access to `deb.debian.org` and `snapshot.debian.org` (or configured
  mirrors).
- **Tools**: `live-build`, `xorriso`, `squashfs-tools`, `grub-efi-amd64-bin`,
  `shim-signed`, `syslinux`, `python3`, `git`.

All build dependencies are installed automatically by `scripts/install-build-deps.sh`
when run inside the container.

## GitHub Actions CI (recommended)

The canonical build runs in `.github/workflows/build-iso.yml` on a GitHub-hosted
`ubuntu-24.04` runner using a privileged `debian:trixie` container.

### Workflow structure

| Job | Runs on | Purpose |
|-----|---------|---------|
| `static` | Every push/PR | Shell/Python/YAML/JSON/XML/QML/desktop syntax checks, package list policy, branding validation, licence audit, repository policy. |
| `build` | Push to non-PR branches, tags, manual dispatch | Installs build deps, verifies package names against trixie indexes, runs static checks, executes `build.sh`, collects manifest and checksums. |
| `release` | Tag push (`v*`) | Downloads build artifact, splits ISO if > 2 GiB, creates GitHub Release with ISO (or parts), manifest, build-info, checksums, and reassembly helper. |

### Triggering a build manually

In the GitHub UI: Actions → Build ISO → Run workflow. Optional input:

- `snapshot_date` — ISO snapshot timestamp in `YYYYMMDDTHHMMSSZ` format. If omitted,
  the commit timestamp is used. This pins all APT mirrors to a specific
  `snapshot.debian.org` archive date for full reproducibility.

### Artifacts

- `aaykra-build-<sha>` — uploaded by the `build` job, contains:
  - `aaykra-<version>-amd64.iso`
  - `manifest.txt` — `Package:Version` list from the installed chroot
  - `build-info.json` — build metadata (see below)
  - `SHA256SUMS`, `SHA512SUMS`

- On tag push (`v*`), the `release` job downloads the artifact, splits the ISO
  into 2 GiB parts if necessary, and publishes a GitHub Release with all assets
  plus a `reassemble.sh` helper.

## Local container build

If you prefer to build locally, use the same `debian:trixie` container that CI uses:

```bash
# From the repository root
docker run --rm --privileged -v "$PWD":/work -w /work debian:trixie \
  bash -c 'apt-get update && apt-get install -y git && ./scripts/ci-build.sh'
```

The container must be `--privileged` because `live-build` needs to mount filesystems
and create device nodes inside the chroot.

### Snapshot builds (reproducible)

To pin the APT mirrors to a specific date:

```bash
SNAPSHOT_DATE=20261201T000000Z ./scripts/ci-build.sh
```

This is equivalent to the `snapshot_date` workflow input. The same `SNAPSHOT_DATE`
is written into `build-info.json` so `scripts/verify-reproducibility.sh` can
compare two builds.

## Build script flow (`build.sh`)

`build.sh` is the single entry point. It:

1. **Validates environment** — must be root on Debian trixie.
2. **Sets `SOURCE_DATE_EPOCH`** — from the latest git commit timestamp, or current
   time if not in a git repo. Exported for reproducible builds.
3. **Prepares a disposable build copy** — copies `config/` to `build/live/config/`.
4. **Renders branding tokens** — `scripts/render-branding.py --write --root build/live/config`
   expands `@AAYKRA_*@` tokens in the copy (not the tracked tree).
5. **Cleans** — `lb clean --purge` (executes `config/auto/clean`).
6. **Configures** — `lb config` (executes `config/auto/config`, which calls
   `lb config noauto ...` with all options).
7. **Builds** — `lb build` (runs bootstrap, chroot, binary stages).
8. **Locates ISO** — finds the produced `*.iso` in the build directory.
9. **Optional size check** — fails if ISO exceeds `AAYKRA_MAX_ISO_BYTES`.
10. **Moves to `out/`** — `aaykra-<version>-amd64.iso`.

## Static validation (`test.sh --static`)

Runs `scripts/validate.sh` which checks:

- Shell syntax (`bash -n`) on all `*.sh` and `config/auto/*`
- Python syntax on `scripts/render-branding.py`
- JSON/UTF-8/LF on all non-binary files
- YAML validity on `.github/workflows/*.yml` and `.github/dependabot.yml`
- XML/desktop-entry/QML basic sanity
- Branding token validation (`render-branding.py --check`)
- Package list syntax and duplicate detection
- Repository policy (no extra APT sources in `config/archives/`)
- `lb config` flags only in `config/auto/config`
- `config/auto/build` must not exist
- `config/auto/clean` must wrap `lb clean noauto`
- No `testing|unstable|sid` in package lists or auto config
- Licence and asset presence

## Package verification (`scripts/verify-packages.sh`)

Run inside the trixie container (or CI) to confirm every package name in the nine
`package-lists/*.list.chroot` files exists in the trixie suite for `amd64` or
`all` architecture. Queries `https://api.ftp-master.debian.org/madison` for each
package. Fails on any missing name.

## Manifest and build info (`scripts/collect-manifest.sh`)

After a successful build, run:

```bash
scripts/collect-manifest.sh out/aaykra-1.0-amd64.iso
```

This:

- Mounts the ISO squashfs (or uses the chroot if available)
- Queries `dpkg-query` for the full package manifest
- Generates `manifest.txt` (`Package:Version` lines)
- Generates `build-info.json` with:
  - Product identity, version, architecture, Debian suite
  - `SOURCE_DATE_EPOCH`, snapshot date, build timestamp
  - Git commit, branch, dirty status, tag
  - Live-build version, kernel version, build container digest
  - ISO SHA-256/512, size
- Generates `SHA256SUMS` and `SHA512SUMS` for ISO, manifest, build-info

## Reproducibility check (`scripts/verify-reproducibility.sh`)

```bash
scripts/verify-reproducibility.sh <build-A-dir> <build-B-dir>
```

Compares two build directories (each with `manifest.txt`, `build-info.json`,
`SHA256SUMS`). Reports:

- Package manifest differences (added/removed/version-changed)
- Product metadata differences
- `SOURCE_DATE_EPOCH` and snapshot date differences
- ISO checksum equality

Exit codes: 0 = identical, 1 = not comparable (snapshot differs), 2 = drift
detected.

## Release splitting (`scripts/make-release-parts.sh`)

GitHub Release assets are limited to 2 GiB. If the ISO exceeds this:

```bash
scripts/make-release-parts.sh --iso out/aaykra-1.0-amd64.iso --out out/release
```

Produces:

- `aaykra-1.0-amd64.iso.part.aa`, `.part.ab`, … (2 GiB chunks)
- `SHA256SUMS`, `SHA512SUMS` (includes all parts, manifest, build-info)
- `aaykra-1.0-amd64.iso.reassemble.sh` — self-contained reassembly + verification

If ISO ≤ 2 GiB, copies the ISO and metadata unchanged (no reassembly script).

## Reassembly (`scripts/reassemble-iso.sh`)

```bash
scripts/reassemble-iso.sh aaykra-1.0-amd64.iso.part.aa
```

Concatenates all `.part.*` files in lexicographic order, verifies each part
against `SHA256SUMS`, optionally verifies the reassembled ISO against a whole-ISO
entry if present, writes the final ISO.

## Directory layout after build

```
out/
├── aaykra-1.0-amd64.iso
├── manifest.txt
├── build-info.json
├── SHA256SUMS
└── SHA512SUMS

build/live/           # disposable, recreated every build
├── config/           # rendered copy of config/
├── chroot/           # live-build chroot
├── binary/           # live-build binary
└── .build/           # live-build state
```

## Troubleshooting

| Symptom | Likely cause |
|---------|--------------|
| `build.sh: must run as root on Debian trixie` | Not root, or `/etc/os-release` not trixie |
| `live-build has no --bootloaders option` | live-build too old; need trixie's `1:20250505+deb13u1` |
| `lb config` fails with unknown option | Option not probed; check `config/auto/config` `supports()` calls |
| Package verification fails | Package name typo, or package moved to different suite |
| ISO > 2.5 GiB | Too many packages; review package lists with `--apt-recommends false` |
| Static validation fails on QML | Unterminated string/comment or brace mismatch in a `.qml` file |

## Security notes

- The build container is privileged; only run trusted code.
- `SOURCE_DATE_EPOCH` is derived from git history; ensure the repo is not
  tampered with before a reproducible build.
- `snapshot.debian.org` mirrors are used when `SNAPSHOT_DATE` is set; otherwise
  the live `deb.debian.org` mirrors are used (not reproducible).
- The ISO is not signed; downstream consumers should verify `SHA256SUMS`
  against a trusted source.