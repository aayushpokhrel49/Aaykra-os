# Aaykra live-build configuration

This directory is the Aaykra control plane for Debian live-build. It is copied
into `build/live/` for every build; live-build never runs against the tracked
tree. The source copy stays immutable so a failed `lb clean --purge` cannot
delete a committed asset.

## Do not build locally

`build.sh` refuses to run unless it is inside Debian 13 (trixie). Use the
GitHub Actions workflow or the privileged `debian:trixie` container documented
in `docs/04-build.md`. Building with an Ubuntu or Linux Mint live-build mixes
tool versions and produces an image that no Aaykra test covers.

## Layout

| Path | Purpose |
|---|---|
| `branding.conf` | Single source for product identity, URLs, ISO labels, live user, and initial desktop defaults. |
| `auto/config` | The only permitted `lb config` invocation. It selects trixie, amd64, UEFI+BIOS, non-free firmware, zstd, and no APT recommends. |
| `auto/clean` | Wrapper around `lb clean noauto`; called only inside the disposable build copy. |
| `archives/` | Intentionally contains only policy; no extra APT repository lists belong here. |
| `package-lists/` | Nine ordered package groups. Comments explain why a group exists; the files are not alphabetical package inventories. |
| `bootloaders/`, `hooks/`, `includes.binary/`, `includes.chroot/` | Added by later stages for boot menus, chroot hooks, and installed root files. |

## Branding tokens

Text templates use the form `@AAYKRA_NAME@`, `@AAYKRA_VERSION@`, and so on.
`scripts/render-branding.py` validates `branding.conf` and expands those tokens
only in `build/live/config/`. It fails on an unknown token or an unexpanded
token after rendering. Never commit a rendered copy of a `[R]` template.

`config/auto/config` sources the unexpanded `branding.conf` directly. That file
therefore must not itself contain `@AAYKRA_*@` tokens.

## Package lists

- One package per line; blank lines and comments are allowed.
- No architecture suffixes, version pins, virtual package names, or package
  list includes. Every entry must resolve to a real amd64 or `all` package in
  Debian trixie.
- Keep the groups separate. Stage 7 removes the `80-installer-live` set after
  installation; it does not scan package names at runtime.
- `scripts/verify-packages.sh` checks every entry against apt indexes before
  the ISO build. CI runs it inside trixie with the official Debian main,
  contrib, non-free, and non-free-firmware components enabled on the build
  host only.

## APT sources

`config/auto/config` owns Debian main, contrib, non-free, and
non-free-firmware. It supports an optional snapshot pin through the
`SNAPSHOT_DATE=YYYYMMDDTHHMMSSZ` environment variable. The build host may add a
temporary official Debian source file so it can verify firmware package names;
that file is not copied into the image.

No third-party APT repository is allowed. Flathub is not an APT source and is
configured separately as a Flatpak remote. `config/archives/` must remain free
of `*.list` and `*.list.chroot` files.

## Generated files

Everything under `build/` and `out/` is disposable and git-ignored. Template
rendering, GTK theme generation, wallpaper conversion, and package installation
happen in the build copy or in a later chroot hook. Rendered derivatives under
`config/includes.chroot/` are committed by `scripts/render-assets.sh`; they are
not generated during the ISO build. This avoids host renderer differences and
keeps the ISO build free of ImageMagick/rsvg dependencies.

## Validation

From the repository root:

```sh
./test.sh --static
```

The static job checks shell syntax, shellcheck, Python, JSON, YAML, XML,
desktop entries, package-list syntax and duplicates, branding tokens, the
licence file, and the repository's no-third-party-APT rules. ISO construction,
QEMU boot, and real-hardware checks are separate stages.
