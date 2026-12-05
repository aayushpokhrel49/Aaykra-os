# Changelog

All notable changes to Aaykra are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.0.0] - 2026-12-05 — "Aurora"

### Added
- Initial release of Aaykra 1.0 "Aurora"
- Debian 13 (trixie) base with XFCE 4.20
- Windows-familiar desktop: bottom-centered panel, Whisker menu, system tray
- Super-key shortcuts: Win (Start), Win+E (Files), Win+D (Desktop), Win+L (Lock), Win+I (Control Panel), Win+A (Quick Settings), Win+arrows (tiling), Win+Shift+S (screenshot), Ctrl+Shift+Esc (Task Manager)
- Alt+Tab with window previews via picom+alttab (xfwm4 native fallback)
- LightDM + slick-greeter with dark theme and Aaykra branding
- Plymouth boot splash with rotating accent arc
- Calamares installer with encryption, LUKS, BitLocker warning
- Welcome app (7 pages): Start, Panel Layout, Theme/Wallpaper, Drivers, Flatpak Apps, Shortcuts, Finish
- Quick Settings popup: Wi-Fi, Bluetooth, Volume, Brightness, Night Light, Battery, Light/Dark mode, Compositor toggle
- Driver helper: NVIDIA (proprietary/open), AMD/Intel firmware, Wi-Fi/BT firmware, CPU microcode
- Flatpak/Flathub system remote with curated catalogue (Steam, Discord, LibreOffice, GIMP, VS Code, etc.)
- Hardware support: NVIDIA/AMD/Intel firmware, Wi-Fi (Intel/Realtek/Broadcom/MediaTek/Atheros/Qualcomm), BT, microcode
- PipeWire + WirePlumber audio stack (no PulseAudio daemon)
- zram (zstd, 50% RAM, priority 100), fstrim.timer, unattended-upgrades (security only)
- Firefox ESR with telemetry/studies/Pocket/sponsored tiles disabled, blank start page
- GRUB theme (UEFI+BIOS), syslinux BIOS fallback, Plymouth theme
- Calamares branding (slideshow, QML, QSS stylesheet)
- 207 packages from Debian trixie (main, contrib, non-free, non-free-firmware)
- No third-party APT repositories; Flathub only optional app source
- Build reproducibility: snapshot.debian.org pinning, SOURCE_DATE_EPOCH from git commit
- Release splitting for GitHub 2 GiB asset limit with reassembly helper

### Security
- Unattended upgrades: Debian-Security origin only, no auto-reboot
- No telemetry, no background network connections
- No Microsoft assets or services
- Secure Boot best-effort signed shim/GRUB chain

### Known Issues
- No Windows 11 Snap Layouts flyout (Win+Z)
- No general Explorer preview pane
- Alt+Tab previews require picom+alttab; xfwm4 fallback available
- No calendar flyout from panel clock
- Secure Boot MOK enrolment untested on all hardware
- HiDPI fractional scaling not configured

---

## Versioning Scheme

| Version | Format | Example |
|---------|--------|---------|
| Major | Breaking changes, new codename | 1.0.0 "Aurora" |
| Minor | Feature additions, same base | 1.1.0 |
| Patch | Bug fixes, package updates | 1.0.1 |

Each major version gets a codename (alphabetical: Aurora, Borealis, Celeste...).

---

## Release Process

1. Tag: `git tag -s v1.0.0 -m "Aaykra 1.0 Aurora"`
2. Push: `git push origin v1.0.0`
3. GitHub Actions builds ISO, splits if >2 GiB, creates Release
4. Verify artifacts: checksums, manifest, build-info
5. Announce: GitHub Discussions, wiki update