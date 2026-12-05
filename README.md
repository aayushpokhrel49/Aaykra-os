# Aaykra

[![Build Status](https://github.com/aaykra-os/aaykra/workflows/Build%20ISO/badge.svg)](https://github.com/aaykra-os/aaykra/actions)
[![License](https://img.shields.io/badge/license-GPL--3.0%20or%20later-blue.svg)](LICENSE)
[![Debian](https://img.shields.io/badge/base-Debian%2013%20(trixie)-A81D33.svg)](https://www.debian.org/)
[![XFCE](https://img.shields.io/badge/desktop-XFCE%204.20-4E9A06.svg)](https://xfce.org/)

**Aaykra 1.0 "Aurora"** — A Debian-based live/install distribution with a Windows-familiar XFCE desktop.

## Overview

Aaykra provides a polished, reproducible Debian 13 (trixie) experience optimized for users transitioning from Windows. It features a bottom-centered panel, Whisker start menu, system tray, window snapping/tiling, and Super-key shortcuts — all familiar to Windows users — while maintaining full Debian compatibility and freedom.

## Key Features

| Feature | Description |
|---------|-------------|
| **Windows-familiar UX** | Bottom-centered panel, Whisker menu, system tray, Super shortcuts, Alt+Tab previews, window snapping/tiling |
| **Debian 13 (trixie) base** | Stable, secure, long-term support; only Debian main/non-free/non-free-firmware repositories |
| **XFCE 4.20** | Lightweight, stable, highly configurable; default compositor picom with rounded corners/shadows |
| **PipeWire + WirePlumber** | Modern audio stack; no PulseAudio daemon |
| **Calamares installer** | Graphical installer with encryption, LUKS, BitLocker warning; live-install flow |
| **Flatpak/Flathub** | System remote configured; curated catalogue in Welcome app; no preinstalled Flatpaks |
| **Security-first** | Unattended security updates only; no telemetry; no third-party APT sources |
| **Hardware support** | NVIDIA/AMD/Intel firmware, Wi-Fi/BT, microcode; one-click driver install via Welcome |

## Targets

| Metric | Target |
|--------|--------|
| Installed idle RAM | < 600 MB |
| ISO size | < 2.5 GB |
| SSD boot to desktop | < 15 s |
| Build reproducibility | Same git commit + snapshot date → same manifest + ISO checksum |

## Quick Start

### Download

Releases are published on [GitHub Releases](https://github.com/aaykra-os/aaykra/releases). Each release includes:
- `aaykra-<version>-amd64.iso` — bootable live/install ISO
- `SHA256SUMS` / `SHA512SUMS` — checksums for ISO, manifest, build-info
- `manifest.txt` — complete package list (`Package:Version`)
- `build-info.json` — build metadata (commit, timestamps, sizes, checksums)

### Installation

1. Write ISO to USB: `sudo dd if=aaykra-1.0-amd64.iso of=/dev/sdX bs=4M status=progress && sync`
2. Boot target machine from USB (UEFI or BIOS)
3. Select "Start Aaykra (Live)" or "Install Aaykra" from boot menu
4. In live session, click **Install Aaykra** on Desktop or run `aaykra-install`
5. Follow Calamares installer (language, keyboard, disk, user, summary)
6. Reboot into installed system

### Live Session

- **User**: `aaykra` (no password)
- **sudo**: available for live user
- **Install**: click "Install Aaykra" on Desktop or run `aaykra-install`

## Secure Boot

Best-effort signed shim and GRUB chain. MOK enrolment may be required on first boot. See [Secure Boot documentation](docs/SECURITY.md).

## Documentation

| Document | Description |
|----------|-------------|
| [CHANGELOG.md](CHANGELOG.md) | Release notes by version and codename |
| [CONTRIBUTING.md](CONTRIBUTING.md) | Build/test rules, no third-party APT, licence policy |
| [SECURITY.md](SECURITY.md) | Live-session threat model, MOK/Secure Boot, reporting |
| [THIRD-PARTY.md](THIRD-PARTY.md) | Debian, Papirus, Inter, Noto, DMZ, Flathub attribution |
| [docs/01-plan.md](docs/01-plan.md) | Product plan, targets, feature matrix, gaps, licensing |
| [docs/02-design-system.md](docs/02-design-system.md) | Visual source of truth and component specifications |
| [docs/03-tree.md](docs/03-tree.md) | Repository tree inventory and path invariants |
| [docs/04-build.md](docs/04-build.md) | GitHub setup, container build, snapshots, artifacts, release splitting |
| [docs/05-testing.md](docs/05-testing.md) | Static, QEMU, and real-hardware matrices; target measurements |
| [docs/06-release.md](docs/06-release.md) | Versioning, tags, checksums, signing, 2 GiB release-asset handling |
| [docs/07-maintenance.md](docs/07-maintenance.md) | Package refresh, branding rename, theme/asset changes, licence audit |
| [docs/08-known-issues.md](docs/08-known-issues.md) | Snap flyout, preview pane, Alt+Tab compositor, calendar, Secure Boot, HiDPI |

## Building

### Prerequisites

- Debian 13 (trixie) host or container
- Root privileges
- ~10 GiB free disk space
- Network access to `deb.debian.org` and `snapshot.debian.org`

### GitHub Actions (recommended)

The canonical build runs in CI on every push/tag. See [build documentation](docs/04-build.md).

### Local Container Build

```bash
docker run --rm --privileged -v "$PWD":/work -w /work debian:trixie \
  bash -c 'apt-get update && apt-get install -y git && ./scripts/ci-build.sh'
```

### Snapshot Builds (reproducible)

```bash
SNAPSHOT_DATE=20261201T000000Z ./scripts/ci-build.sh
```

## Architecture

```
Aaykra/
├── assets/                 # Original source art (CC BY-SA 4.0)
├── config/                 # live-build control plane
│   ├── auto/config         # Only lb config invocation
│   ├── package-lists/      # 9 ordered package groups (207 packages)
│   ├── hooks/              # Chroot/binary hooks (theme, services, cleanup, verify)
│   └── includes.chroot/    # Installed system files
├── scripts/                # Build, render, verify, release tools
├── tests/                  # QEMU harness (Stage 8)
├── docs/                   # Full documentation
├── .github/workflows/      # CI pipeline (static → build → release)
└── build.sh / test.sh      # Entry points
```

## License

- **Code & documentation**: GPL-3.0-or-later
- **Original artwork**: CC BY-SA 4.0
- **Debian packages**: Their respective licenses

See [LICENSE](LICENSE), [THIRD-PARTY.md](THIRD-PARTY.md).

## Support

- **Issues**: https://github.com/aaykra-os/aaykra/issues
- **Discussions**: https://github.com/aaykra-os/aaykra/discussions
- **Wiki**: https://github.com/aaykra-os/aaykra/wiki

## Known Limitations

- No Windows 11 Snap Layouts flyout (Win+Z)
- No general Explorer preview pane
- Alt+Tab previews require picom+alttab; xfwm4 fallback available
- No calendar flyout from panel clock
- Secure Boot MOK enrolment untested on all hardware
- HiDPI fractional scaling not configured

See [docs/08-known-issues.md](docs/08-known-issues.md) for details.