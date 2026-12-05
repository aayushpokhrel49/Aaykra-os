# Maintenance Documentation

This document describes ongoing maintenance procedures for Aaykra: package refresh, branding changes, theme/asset updates, and licence audits.

## Package Refresh

### Regular Updates

Debian trixie receives security updates via `unattended-upgrades` (security origin only). For ISO rebuilds:

### Monthly Rebuild

```bash
# Pull latest trixie packages
SNAPSHOT_DATE=$(date -u +%Y%m%dT%H%M%SZ) ./scripts/ci-build.sh

# Verify
./test.sh --static
sha256sum -c out/SHA256SUMS
```

### Quarterly Full Review

1. Check for new Debian packages relevant to Aaykra
2. Review removed/obsolete packages
3. Update `config/package-lists/*.list.chroot` if needed
4. Run `scripts/verify-packages.sh`
5. Rebuild and test

### Adding a Package

1. Identify correct package list (00-base through 80-installer-live)
2. Add package name (one per line, no architecture suffix)
3. Add comment explaining why
4. Run `scripts/verify-packages.sh`
5. Rebuild and test

### Removing a Package

1. Remove from package list
2. Check reverse dependencies: `apt-cache rdepends <package>`
3. Remove any associated config/hooks
6. Rebuild and test

### Version Pinning (for reproducibility)

Use `SNAPSHOT_DATE` to pin entire archive:
```bash
SNAPSHOT_DATE=20261201T000000Z ./scripts/ci-build.sh
```

This pins all mirrors to `snapshot.debian.org` for that date.

## Branding Changes

### Changing Product Name/Version/Codename

1. Edit `config/branding.conf`:
   ```
   AAYKRA_NAME="NewName"
   AAYKRA_VERSION="2.0"
   AAYKRA_CODENAME="Borealis"
   AAYKRA_DEBIAN_VERSION="13.8"
   ```
2. Update `CHANGELOG.md` with new version entry
3. Run `scripts/render-branding.py --write --root config`
4. Verify: `grep -r "NewName" config/` (should only be in branding.conf and rendered copies)
5. Rebuild and test

### Changing URLs

Update in `config/branding.conf`:
```
AAYKRA_HOMEPAGE="https://new.example.com"
AAYKRA_BUG_REPORT_URL="https://new.example.com/issues"
AAYKRA_SUPPORT_URL="https://new.example.com/discussions"
AAYKRA_DEBIAN_MIRROR="https://mirror.example.com/debian"
AAYKRA_DEBIAN_SECURITY_MIRROR="https://mirror.example.com/debian-security"
```

### Changing Live User

```
AAYKRA_LIVE_USER="newuser"
AAYKRA_LIVE_USER_FULLNAME="New User"
```

Must be lowercase, no spaces.

### Changing Defaults

```
AAYKRA_DEFAULT_MODE="dark"
AAYKRA_DEFAULT_ACCENT="purple"
AAYKRA_DEFAULT_PANEL="top-left"
AAYKRA_DEFAULT_COMPOSITOR="xfwm4"
AAYKRA_DEFAULT_WALLPAPER_LIGHT="paper-sky"
AAYKRA_DEFAULT_WALLPAPER_DARK="graphite-bloom"
```

After changes:
1. Run `scripts/render-branding.py --write --root config`
2. Run `scripts/render-assets.sh` (if wallpaper defaults changed)
3. Run `./test.sh --static`
4. Rebuild and test

## Theme/Asset Changes

### Adding a Wallpaper

1. Create source SVG in `assets/wallpapers/` (3840×2160 recommended)
2. Add entry to `assets/wallpapers/manifest.json`:
   ```json
   {
     "id": "new-wallpaper",
     "name": "New Wallpaper",
     "mode": "light",
     "pair": "paired-dark-wallpaper",
     "source": "new-wallpaper.svg",
     "installed": "/usr/share/backgrounds/aaykra/new-wallpaper.jpg",
     "thumbnail": "/usr/share/backgrounds/aaykra/thumbnails/new-wallpaper.jpg"
   }
   ```
3. Ensure pair is reciprocal (paired wallpaper's `pair` points back)
4. Run `scripts/render-assets.sh`
5. Verify: `./test.sh --static`

### Changing Accent Colors

1. Edit `config/includes.chroot/usr/share/aaykra/theme/tokens.json`
2. Add new accent entry:
   ```json
   "teal": {
     "primary": "#14B8A6",
     "primary_hover": "#0D9488",
     "primary_active": "#0F766E"
   }
   ```
3. Add to `VALID_ACCENTS` in `theme.py` and `welcome.py`
4. Update `config/branding.conf` default if desired
5. Regenerate CSS: `scripts/render-assets.sh` (if SVG sources reference tokens)
6. Rebuild and test

### Changing GTK Theme Overlay

1. Edit `config/includes.chroot/usr/share/aaykra/theme/gtk-3.0/aaykra.css`
2. Edit `config/includes.chroot/usr/share/aaykra/theme/gtk-4.0/aaykra.css`
3. Run `scripts/render-assets.sh` (rebuilds themes via hook 0015)
4. Run `./test.sh --static`
7. Rebuild and test

### Changing xfwm4 Assets

1. Replace XPM files in `assets/boot/` or theme directories
2. Or regenerate from SVG sources (if available)
3. Run `scripts/render-assets.sh`
4. Rebuild and test

### Changing Fonts

1. Add font package to appropriate package list
2. Update `config/branding.conf` defaults:
   ```
   AAYKRA_DEFAULT_FONT_UI="NewFont 10"
   AAYKRA_DEFAULT_FONT_MONO="NewMono 10"
   AAYKRA_DEFAULT_FONT_DOCUMENT="NewDoc 10"
   ```
3. Update `config/includes.chroot/usr/share/aaykra/theme/tokens.json`
4. Update fontconfig: `config/includes.chroot/etc/fonts/conf.d/60-aaykra.conf`
5. Rebuild and test

### Adding App Icons

1. Create SVG in `assets/brand/app-icons/`
2. Run `scripts/render-assets.sh` (generates PNG sizes)
3. Add desktop entry in `config/includes.chroot/usr/local/share/applications/`
4. Rebuild and test

## Licence Audit

### Quarterly Audit

1. Run `./test.sh --static` (includes licence checks)
2. Review `THIRD-PARTY.md` for new/changed packages
3. Verify `LICENSE` (GPL-3.0) and `assets/LICENSE` (CC BY-SA 4.0) present
4. Check `config/package-lists/` for new packages and their licences
5. Update `THIRD-PARTY.md` if new packages added

### Adding a Package

1. Determine package licence: `apt-cache show <package> | grep License`
2. Add to appropriate category in `THIRD-PARTY.md`
3. Verify licence compatibility with GPL-3.0-or-later
3. For non-GPL-compatible: document exception rationale

### Licence Compatibility Matrix

| Licence | Compatible with GPL-3.0? | Notes |
|---------|-------------------------|-------|
| GPL-3.0+ | Yes | |
| LGPL-3.0+ | Yes | |
| LGPL-2.1+ | Yes | |
| MIT | Yes | |
| BSD-3-Clause | Yes | |
| Apache-2.0 | Yes | GPL-3.0 compatible |
| MPL-2.0 | Yes | GPL-3.0 compatible |
| OFL-1.1 (fonts) | Yes | Font exception |
| CC BY-SA 4.0 | Yes | For artwork |
| Proprietary | No | Not in base ISO (Flatpak only) |

### Prohibited Licences

- Non-commercial licences (CC BY-NC, etc.)
- Licences requiring fee for distribution
- Licences incompatible with GPL-3.0 (e.g., CDDL, EPL-1.0 without secondary licence)

### Audit Checklist

- [ ] All packages in `config/package-lists/` have compatible licences
- [ ] `THIRD-PARTY.md` is up to date
- [ ] `assets/LICENSE` present (CC BY-SA 4.0)
- [ ] Root `LICENSE` present (GPL-3.0-or-later)
- [ ] No Microsoft assets in `assets/`
- [ ] No proprietary blobs in base ISO (Flatpak only)
- [ ] SPDX headers in source files where applicable

## Automated Checks

### CI Pipeline

`.github/workflows/build-iso.yml` runs:
1. `./test.sh --static` (includes licence checks)
2. `scripts/verify-packages.sh` (package existence)
3. Build ISO
4. `scripts/collect-manifest.sh` (generates manifest, build-info, checksums)
5. Release splitting and verification

### Local Pre-Commit

Add to `.git/hooks/pre-commit`:
```bash
#!/bin/bash
./test.sh --static || exit 1
```

## Dependency Management

### Build Dependencies

Defined in `scripts/install-build-deps.sh`. Review quarterly.

### Runtime Dependencies

Managed via `config/package-lists/*.list.chroot`. No external repositories.

### Flatpak Apps

Curated in `usr/share/aaykra/apps.json`. Review per release:
- Remove abandoned/unmaintained apps
- Add popular new apps
- Verify Flathub availability

## Documentation Maintenance

### Update Triggers

| Doc | Trigger |
|-----|---------|
| `README.md` | New features, changed defaults |
| `CHANGELOG.md` | Every release |
| `CONTRIBUTING.md` | Process changes |
| `SECURITY.md` | New threat model, Secure Boot changes |
| `THIRD-PARTY.md` | Package additions/removals |
| `docs/01-plan.md` | Architecture changes |
| `docs/02-design-system.md` | Visual/UX changes |
| `docs/03-tree.md` | File structure changes |
| `docs/04-build.md` | Build process changes |
| `docs/05-testing.md` | New test procedures/hardware |
| `docs/06-release.md` | Release process changes |
| `docs/07-maintenance.md` | Maintenance process changes |
| `docs/08-known-issues.md` | New/closed issues |

### Documentation Standards

- Markdown format
- Relative links within repo
- Code blocks for commands
- Tables for structured data
- Version-specific notes clearly marked

## Backup and Recovery

### Repository

- Git history is primary backup
- Push to GitHub (primary) and mirror if desired
- Tags are immutable release points

### Build Artifacts

- GitHub Actions artifacts retained 90 days
- Release assets permanent on GitHub Releases
- Local `out/` directory is disposable

### Configuration

All configuration in git:
- `config/branding.conf`
- `config/package-lists/`
- `config/auto/`
- `config/hooks/`
- `config/includes.chroot/`
- `scripts/`
- `assets/`

## Disaster Recovery

### Lost Build Environment

1. Fresh Debian trixie container
2. `git clone` repository
3. `./scripts/ci-build.sh`
4. Verify artifacts match last release checksums

### Corrupted Repository

1. `git clone` from GitHub
2. Verify commit history: `git log --oneline -20`
3. Check tags: `git tag -l`
4. Rebuild from latest tag

### Compromised Keys

1. Revoke GPG key
2. Generate new key
3. Update GitHub GPG keys
4. Re-sign tags: `git tag -s -f vX.Y.Z`
5. Force push tags: `git push origin --tags --force`

## Monitoring

### Build Health

- GitHub Actions: check workflow runs
- Static validation: must pass
- Build time: track trends
- Artifact size: track ISO size

### Security

- Watch Debian Security Advisories (DSA)
- Monitor Flatpak app updates
- Watch for CVE in included packages
- `unattended-upgrades` handles Debian security

### Performance

- Track ISO size over time
- Track boot time on reference hardware
- Track idle RAM on reference hardware