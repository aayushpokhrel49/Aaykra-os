# Contributing to Aaykra

Thank you for your interest in contributing to Aaykra! This document outlines the rules for building, testing, and submitting changes.

## Build Rules

### Required Environment

- **Base OS**: Debian 13 (trixie) — the build script refuses to run on any other distribution or version
- **Privileges**: Root (required by `live-build` for chroot operations)
- **Disk space**: ~10 GiB free for build tree and temporary files
- **Network**: Access to `deb.debian.org` and `snapshot.debian.org` (or configured mirrors)

### Build Process

The only entry points are `build.sh` and `test.sh`. Do not run `lb config` or `lb build` directly.

```bash
# Static validation only
./test.sh --static

# Full build (requires root on trixie)
sudo ./build.sh
```

### GitHub Actions CI

The canonical build runs in `.github/workflows/build-iso.yml`:
- **Static job**: Runs on every push/PR (shell/Python/YAML/JSON/XML/QML/desktop syntax, package list policy, branding, licence, repo policy)
- **Build job**: Runs on push to non-PR branches, tags, manual dispatch (installs deps, verifies packages, builds ISO, collects manifest)
- **Release job**: Runs on tag push (`v*`) (downloads artifact, splits ISO if >2 GiB, creates GitHub Release)

## Test Rules

### Static Validation

```bash
./test.sh --static
```

Checks:
- Shell syntax (`bash -n`) on all `*.sh` and `config/auto/*`
- Python syntax on `scripts/render-branding.py`
- JSON/UTF-8/LF on all non-binary files
- YAML validity on `.github/workflows/*.yml` and `.github/dependabot.yml`
- XML/desktop-entry/QML basic sanity
- Branding token validation (`render-branding.py --check`)
- Package list syntax and duplicate detection
- Repository policy (no extra APT sources in `config/archives/`)
- `lb config` flags only in `config/auto/config`
- No `testing|unstable|sid` in package lists or auto config
- Licence and asset presence

### QEMU Testing (Stage 8)

```bash
./test.sh --qemu out/aaykra-1.0-amd64.iso
```

Runs:
- BIOS boot → live desktop
- UEFI boot → live desktop
- Install flow (guided Calamares) → qcow2 for first-boot inspection

### Real Hardware Testing

Required for:
- Wi-Fi firmware (Intel, Realtek, Broadcom, MediaTek, Atheros, Qualcomm)
- Bluetooth audio
- NVIDIA/AMD/Intel GPU drivers
- Suspend/resume
- Printer discovery
- Secure Boot MOK enrolment
- HiDPI fractional scaling

Document results in `docs/05-testing.md`.

## Licence Policy

### Code & Documentation

- **License**: GPL-3.0-or-later
- All source files must include SPDX header where applicable
- Root `LICENSE` file contains full GPL-3.0 text

### Artwork

- **License**: CC BY-SA 4.0
- Original assets in `assets/` must include attribution
- No Microsoft assets, icons, wallpapers, sounds, logos, or theme names

### Third-Party

- Debian packages: their respective licenses (documented in `THIRD-PARTY.md`)
- Flathub apps: their respective licenses
- No bundled third-party code without licence review

## No Third-Party APT

**Strict rule**: No third-party APT repositories are allowed in the image.

- `config/archives/` intentionally contains only a policy README
- Debian main, contrib, non-free, non-free-firmware are configured by `config/auto/config`
- Flathub is not an APT source (added via `flatpak remote-add` in hook 0050)
- Any future third-party repository requires:
  1. Design review (architectural fit)
  2. Licence review (compatible with GPL-3.0-or-later)
  3. Security review (trustworthiness, maintenance)
  4. Reproducibility impact assessment

## Package Selection

### Adding Packages

1. Add to appropriate `config/package-lists/*.list.chroot`
2. Run `scripts/verify-packages.sh` to confirm existence in trixie
3. Update documentation if new dependency category
4. Ensure `--apt-recommends false` keeps dependency chain minimal

### Removing Packages

1. Remove from package list
2. Check reverse dependencies
3. Update hooks if configuration was specific to that package

### Version Pinning

- Do not pin versions in package lists (use trixie's versions)
- For reproducibility, use `SNAPSHOT_DATE` to pin entire archive

## Visual Changes

### Theme/Asset Changes

1. Edit source SVGs in `assets/`
2. Run `scripts/render-assets.sh` to regenerate PNG/JPEG/XPM derivatives
3. Commit both source and rendered assets
4. Run `./test.sh --static` to verify no drift

### Branding Changes

1. Update `config/branding.conf`
2. Run `scripts/render-branding.py --write --root config`
3. Verify token expansion in `build.sh` disposable copy

## Code Style

### Shell

- 4-space indentation (enforced by `.editorconfig`)
- `set -Eeuo pipefail` in all scripts
- `shellcheck` clean (CI runs shellcheck on all `*.sh`)
- Functions for repeated logic
- `die`/`note`/`warn` helpers for consistent output

### Python

- 4-space indentation
- Type hints for public functions
- `ast.parse` syntax check in CI
- No external dependencies beyond stdlib

### YAML/JSON

- 2-space indentation
- No trailing whitespace
- UTF-8, LF line endings

## Pull Request Process

1. Fork and create feature branch
2. Run `./test.sh --static` locally
3. Ensure CI passes (static checks)
4. Submit PR with clear description
5. Maintainer review (static + QEMU if visual/boot changes)
5. Squash merge to main

## Reporting Issues

- **Bugs**: Use GitHub Issues with `bug` label
- **Security**: See [SECURITY.md](SECURITY.md)
- **Feature requests**: Use GitHub Discussions

## Code of Conduct

This project follows the [Contributor Covenant](https://www.contributor-covenant.org/version/2/1/code_of_conduct/). By participating, you agree to uphold this code.

## Questions?

- **Discussions**: https://github.com/aaykra-os/aaykra/discussions
- **Issues**: https://github.com/aaykra-os/aaykra/issues
- **Wiki**: https://github.com/aaykra-os/aaykra/wiki