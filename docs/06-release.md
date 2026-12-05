# Release Documentation

This document describes the versioning, tagging, checksums, signing, and release asset handling for Aaykra.

## Versioning Scheme

| Version | Format | Example |
|---------|--------|---------|
| Major | Breaking changes, new codename | 1.0.0 "Aurora" |
| Minor | Feature additions, same base | 1.1.0 |
| Patch | Bug fixes, package updates | 1.0.1 |

Each major version gets an alphabetical codename: Aurora, Borealis, Celeste, Dawn...

## Release Process

### 1. Prepare Release

```bash
# Ensure working tree is clean
git status

# Run full static validation
./test.sh --static

# Build ISO in clean container (or use CI)
docker run --rm --privileged -v "$PWD":/work -w /work debian:trixie \
  bash -c './scripts/ci-build.sh'

# Verify artifacts
ls -lh out/
sha256sum -c out/SHA256SUMS
```

### 2. Create Tag

```bash
# Signed tag with release notes
git tag -s v1.0.0 -m "Aaykra 1.0 Aurora

See CHANGELOG.md for details.

ISO: aaykra-1.0-amd64.iso
SHA256: $(sha256sum out/aaykra-1.0-amd64.iso | cut -d' ' -f1)"

# Push tag
git push origin v1.0.0
```

### 3. GitHub Actions Release

The workflow `.github/workflows/build-iso.yml` automatically:
1. Triggers on tag push (`v*`)
2. Downloads build artifact
4. Splits ISO if > 2 GiB (GitHub release asset limit)
5. Creates GitHub Release with:
   - ISO (or parts)
   - `manifest.txt`
   - `build-info.json`
   - `SHA256SUMS`, `SHA512SUMS`
   - `reassemble.sh` (if split)

### 4. Verify Release

```bash
# Download release assets
gh release download v1.0.0

# Verify checksums
sha256sum -c SHA256SUMS

# If split, reassemble
./aaykra-1.0-amd64.iso.reassemble.sh

# Verify reassembled ISO
sha256sum aaykra-1.0-amd64.iso
```

## Checksums

### Generation

`scripts/collect-manifest.sh` generates:
- `SHA256SUMS` — SHA-256 for ISO, manifest.txt, build-info.json
- `SHA512SUMS` — SHA-512 for same files

Format:
```
<sha256>  <filename>
<sha512>  <filename>
```

### Verification

```bash
# Single file
sha256sum -c SHA256SUMS 2>&1 | grep aaykra-1.0-amd64.iso

# All files
sha256sum -c SHA256SUMS
sha512sum -c SHA512SUMS
```

## Signing

### Tag Signing

Tags are signed with maintainer's GPG key (`git tag -s`).

### ISO Signing (Future)

Planned: Detached GPG signatures for ISO files.
- `aaykra-1.0-amd64.iso.sig` (detached signature)
- Published alongside ISO on GitHub Release
- Verification: `gpg --verify aaykra-1.0-amd64.iso.sig aaykra-1.0-amd64.iso`

### Checksum Signing (Future)

Planned: Signed checksum files.
- `SHA256SUMS.sig` (clear-signed)
- Verification: `gpg --verify SHA256SUMS.sig`

## Release Asset Handling

### GitHub 2 GiB Limit

GitHub Release assets are limited to 2 GiB (2,147,483,648 bytes). Aaykra ISO target is < 2.5 GB.

### Splitting Strategy

If ISO > 2 GiB, `scripts/make-release-parts.sh` splits it:

```bash
scripts/make-release-parts.sh --iso out/aaykra-1.0-amd64.iso --out out/release
```

Produces:
- `aaykra-1.0-amd64.iso.part.aa` (first 2 GiB)
- `aaykra-1.0-amd64.iso.part.ab` (remainder, ≤ 2 GiB)
- `SHA256SUMS` (includes parts + manifest + build-info)
- `SHA512SUMS`
- `aaykra-1.0-amd64.iso.reassemble.sh` (self-contained reassembly + verification)

### Reassembly

```bash
# From release assets directory
./aaykra-1.0-amd64.iso.reassemble.sh
```

Or manual:
```bash
cat aaykra-1.0-amd64.iso.part.aa aaykra-1.0-amd64.iso.part.ab > aaykra-1.0-amd64.iso
sha256sum -c SHA256SUMS  # verifies parts
```

### Reassembly Script

The generated `reassemble.sh`:
- Concatenates parts in lexicographic order (`.part.aa`, `.part.ab`, ...)
- Verifies each part against `SHA256SUMS`
- Optionally verifies reassembled ISO against whole-ISO entry
- Outputs verified ISO

## Release Artifacts

### Always Present

| File | Description |
|------|-------------|
| `aaykra-<version>-amd64.iso` | Bootable ISO (if ≤ 2 GiB) |
| `aaykra-<version>-amd64.iso.part.aa` | First 2 GiB chunk (if split) |
| `aaykra-<version>-amd64.iso.part.ab` | Second chunk (if split) |
| `aaykra-<version>-amd64.iso.reassemble.sh` | Reassembly helper (if split) |
| `manifest.txt` | `Package:Version` list from built chroot |
| `build-info.json` | Build metadata (commit, timestamps, sizes, checksums) |
| `SHA256SUMS` | SHA-256 for all assets |
| `SHA512SUMS` | SHA-512 for all assets |

### build-info.json Schema

```json
{
  "product": {
    "name": "Aaykra",
    "version": "1.0",
    "codename": "Aurora",
    "architecture": "amd64",
    "debian_version": "13.8",
    "debian_suite": "trixie"
  },
  "build": {
    "source_date_epoch": 1733443200,
    "snapshot_date": "20261201T000000Z",
    "timestamp": "2026-12-05T12:00:00Z",
    "commit": "abcdef123456...",
    "branch": "main",
    "dirty": false,
    "tag": "v1.0.0",
    "live_build_version": "1:20250505+deb13u1",
    "kernel_version": "6.12.0",
    "iso_sha256": "abc123...",
    "iso_sha512": "def456...",
    "iso_size_bytes": 2147483648
  },
  "build_image": {
    "name": "debian",
    "tag": "trixie",
    "digest": "sha256:..."
  }
}
```

## Release Checklist

- [ ] Static validation passes (`./test.sh --static`)
- [ ] Package verification passes (`scripts/verify-packages.sh`)
- [ ] ISO builds successfully (`./build.sh` in trixie container)
- [ ] ISO size < 2.5 GB
- [ ] QEMU live boot passes (BIOS + UEFI)
- [ ] QEMU install flow passes
- [ ] Real hardware testing documented (at least one platform)
- [ ] Checksums verified (`sha256sum -c SHA256SUMS`)
- [ ] Tag created and signed (`git tag -s vX.Y.Z`)
- [ ] Tag pushed (`git push origin vX.Y.Z`)
- [ ] GitHub Release created automatically
- [ ] Release assets verified (download, checksum, reassemble if split)
- [ ] Release notes published (GitHub Release description)
- [ ] Changelog updated (`CHANGELOG.md`)
- [ ] Documentation updated if needed
- [ ] Announcement posted (GitHub Discussions, wiki)

## Post-Release

### Maintenance

- Patch releases: `git tag -s v1.0.1 -m "Aaykra 1.0.1"` (patch only)
- Security updates: Trigger rebuild with new `SNAPSHOT_DATE` or wait for next scheduled build
- Package updates: Handled by Debian security (automatic via unattended-upgrades)

### Deprecation

- Old releases remain on GitHub Releases
- No automatic cleanup
- Documentation notes EOL status if applicable