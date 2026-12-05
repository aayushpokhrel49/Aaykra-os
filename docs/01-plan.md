# Aaykra 1.0 "Aurora" — build plan

**Status:** Stage 1 — architecture, design system, and repository tree. No ISO is built locally.
**Date:** 2026-12-05
**Base:** Debian 13.8 "trixie" (current stable, released 2026-11-21), amd64.
**Build host:** GitHub Actions → privileged `debian:trixie` container → live-build.
**Working name:** **Aaykra** (taken from the repository directory). Core product strings, version, URLs, ISO labels, live-user name, and generated-file tokens come from `config/branding.conf`; desktop-entry display names, theme directory names, and art filenames are covered by the documented rename checklist in `docs/07-maintenance.md`.
**Tagline:** *Familiar. Fast. Yours.*
**Release codename:** Aurora.

> Aaykra is an independent project. It is not affiliated with Microsoft. No Microsoft icons, wallpapers, fonts, sounds, logos, or trade dress are used. "Windows" appears only as a nominative reference in the migration cheat sheet and documentation.

---

## 1. Product definition

Aaykra is a Debian stable XFCE desktop for people arriving from Windows 10/11. It keeps the familiar geometry — bottom taskbar, Start-style search, tray, Explorer-like files, Win-key shortcuts, snap zones — but removes upsells, telemetry, web widgets, Cortana-style assistants, and vendor app stores. It is a conventional Debian system underneath: `apt`, Debian security updates, Debian kernels and firmware, and Flatpak only as an opt-in application channel.

### Non-goals

- No Windows application compatibility layer (Wine/Bottles) in the base image; Bottles is offered as an optional Flatpak.
- No HDR, VRR, per-monitor fractional scaling, or Windows Hello equivalent. X11/XFCE limitations are documented, not hidden.
- No Microsoft Store, Microsoft account, Copilot, ads, news feed, weather widget, or telemetry.
- No third-party APT repositories. Flathub is the only non-Debian software source and is isolated from the base OS.

### Hard targets and gates

| Target | Gate | Measurement |
|---|---|---|
| Idle RAM, installed system | **< 600 MB** | `free -m` and sum of RSS after 5 min idle, no browser/store open; 1920×1080, one monitor |
| ISO size | **< 2.5 GB** | `stat -c %s` after build; build fails above the gate |
| Boot to desktop, installed on SSD | **< 15 s** | `systemd-analyze` plus stopwatch from GRUB selection to usable panel; warm and cold boot recorded |
| Base | Debian stable only | `apt-cache policy`, no testing/unstable/mixed pins |
| Build reproducibility | Same git commit + same snapshot date → same package manifest and ISO checksum (best effort; see §8) | CI artifact `manifest.txt`, `build-info.json`, SHA-256 |
| Live/installed boot | BIOS and UEFI | QEMU/KVM test matrix + real hardware |

The 600 MB target is for the **installed** system. A live ISO keeps the squashfs and page cache in RAM; `free -m` on live media is not a valid idle-RAM measurement and will be reported separately.

---

## 2. Architecture

### 2.1 Build pipeline

```text
GitHub push/tag/manual
        │
        ▼
ubuntu-24.04 runner
  ├─ prune preinstalled SDKs to free ≥ 30 GB
  ├─ docker run --privileged debian:trixie
  │    ├─ apt install live-build + build deps
  │    └─ ./build.sh
  │         ├─ lb clean --purge
  │         ├─ config/auto/config  (single source of lb config flags)
  │         ├─ lb build
  │         │    bootstrap → chroot → binary
  │         ├─ out/aaykra-1.0-amd64.iso
  │         ├─ out/SHA256SUMS, SHA512SUMS
  │         ├─ out/manifest.txt, build-info.json
  │         └─ size gate
  └─ upload artifact; on tag, release ISO or split parts
```

Why a privileged Debian container: live-build needs loop devices, mounts, `chroot`, `debootstrap`, and exact Debian bootloader tools. Building on the Ubuntu host with Ubuntu's live-build would mix tool versions. The container pins the build OS to the target stable release.

Why `config/auto/config`: it keeps the entire `lb config` invocation in the repository instead of relying on a developer's shell history. `build.sh` only cleans, builds, and reports.

### 2.2 Runtime layers

```text
Firmware / UEFI or BIOS
  → syslinux (BIOS) or GRUB + shim (UEFI)
  → Linux 6.12 + initramfs + Plymouth splash
  → live-boot: read-only squashfs (zstd) + tmpfs overlay
  → systemd
  → LightDM + slick-greeter (live autologin)
  → XFCE 4.20 session
      ├─ xfwm4 + picom (rounded corners, shadows, fade; blur off)
      ├─ xfce4-panel + Whisker Menu + docklike + tray applets
      ├─ PipeWire + WirePlumber
      ├─ NetworkManager + Blueman + CUPS
      └─ Aaykra Welcome (first run)
  → Calamares (live-facing installer; removed after install) → rsync unpack to disk
  → installed system: same desktop, security-only updates, Flathub configured
```

### 2.3 Why XFCE and not Plasma

XFCE 4.20 is the best fit for a < 600 MB idle-RAM target while still supporting a polished panel, a real window manager with tiling, a mature GTK stack, and stable Debian packaging. Plasma 6 can do rounded corners, previews, and snap layouts more natively, but a trimmed Plasma session plus KWin, KDE Frameworks, and Qt theming is materially heavier and has more moving services. The requested RAM ceiling dominates. The cost is documented in §7: XFCE cannot reproduce the Windows 11 *Snap Layouts flyout* or a true Explorer preview pane without custom, fragile components.

### 2.4 Compositing and Alt+Tab decision

There is a real conflict in XFCE:

- xfwm4's native Alt+Tab thumbnails require **xfwm4's compositor**.
- picom's rounded corners/shadows require **picom to be the compositor**.
- Running both is unsupported and causes flicker/artifacts.

Default plan: **picom is the compositor**, with rounded corners, soft shadows, fade, and blur off. Alt+Tab previews are provided by `alttab` (Debian 1.7.1, packaged), which captures window thumbnails through XComposite while picom redirects windows. xfwm4's own cycle binding is kept on `Super+Tab` as a fallback. If QEMU/real-hardware testing shows `alttab` black thumbnails or instability, the default flips to **xfwm4 compositor + native previews**, and picom becomes the opt-in "rounded corners" mode. The Welcome app exposes both presets regardless. This decision will be made once, after the Stage 6 configuration is exercised on the first CI-built ISO, not left to users by accident.

---

## 3. Feature implementation matrix

Versions below were verified against Debian trixie on 2026-12-05. A later build will pick up trixie point-release/security updates.

| Requested behavior | Implementation | Status / caveat |
|---|---|---|
| Debian stable, live-build, amd64 | Debian 13.8 trixie; live-build 1:20250505+deb13u1; hybrid ISO | Proven Debian toolchain |
| XFCE desktop | XFCE 4.20 (panel 4.20.4, settings 4.20.1, Thunar 4.20.2) | Light, stable, GTK3 |
| LightDM + themed greeter | LightDM + `slick-greeter` 2.0.9 + original wallpaper/logo | Slick greeter is packaged in Debian trixie |
| Calamares, branded, slideshow | `calamares` 3.3.14 (Qt6/KF6), own settings/branding/QML slideshow | Debian's calamares-settings-debian will be used as a technical reference, not copied as branding |
| PipeWire audio | `pipewire` 1.4.2, `pipewire-pulse`, `wireplumber` 0.5.8, Bluetooth SPA plugin | No PulseAudio daemon |
| Bottom taskbar, left/center | xfce4-panel + `xfce4-docklike-plugin` 0.4.3; four full panel XML layouts (bottom/top × left/center) | Welcome app writes the chosen layout and restarts the panel |
| Start menu | Whisker Menu 2.9.2: search, favorites, recent, power | Branded launcher icon and categories |
| Tray: network, volume, battery, clock, notifications | nm-applet, xfce4-pulseaudio-plugin, power-manager plugin, clock, xfce4-notifyd plugin | All native XFCE/GTK |
| Quick settings popup | Custom GTK3/Python `aaykra-quick-settings`: Wi-Fi, Bluetooth, volume, brightness, night light, dark/light, battery, settings, lock, power | No native XFCE equivalent; built for this distro. Wi-Fi list itself stays in nm-applet to avoid duplicating a network editor |
| Snap halves/quarters, Super+arrows, edge tiling | xfwm4 native tile actions and drag-to-edge/corner; `Super+arrows`, `Super+Shift+arrows` for quarters | Functional parity. The Windows 11 hover flyout is **not** reproduced; see §7 |
| Alt+Tab previews | `alttab` + picom (default); xfwm4 native previews as fallback preset | Must be validated on real GPUs; see §2.4 |
| Super+D / E / L / Shift+S | xfwm4 show-desktop, Thunar, light-locker, xfce4-screenshooter | Additional Super+I settings, Super+Shift+Esc or Ctrl+Shift+Esc Task Manager, Super+A quick settings |
| Explorer-like file manager | Thunar 4.20: breadcrumbs, sidebar, tabs, thumbnails, **image preview side pane** | Not a general Explorer preview pane. Thunar 4.20 only previews images; Nemo 6.4.5 in trixie predates its new preview pane, and Dolphin would drag in KDE. See §7 |
| Modern flat theme, rounded, shadows | Original Aaykra overlay on Adwaita (GTK3), libadwaita color tokens (GTK4), Papirus icons, DMZ white cursor, Inter/Noto fonts | One cohesive, update-safe, openly licensed stack |
| Light/dark one-click, GTK/Qt/terminal/browser | `aaykra-theme` writes xfconf, gsettings, GTK CSS tokens, terminal palette, and Qt GTK platform theme env; Firefox follows GTK through the system `prefers-color-scheme` override | Flatpak apps follow portal dark mode but not the custom accent; documented |
| Picom, blur optional/off | `picom` 12.5, GLX with xrender fallback, 12 px corners, shadows, 160 ms fade, blur disabled | Preset can fall back to xfwm4 compositor |
| 3 light + 3 dark wallpapers | Original SVG sources rendered to 3840×2160 JPEG | Original artwork, CC BY-SA 4.0 |
| Plymouth, GRUB, LightDM, lock screen | Original spinner theme, GRUB theme, slick greeter theme, light-locker uses greeter/GTK | Lock-screen behavior must be tested with suspend/unlock |
| Branding: logo, os-release, about, welcome | Single `config/branding.conf`; generated os-release/lsb-release/issue; original SVG mark; About page | Renamable with the `docs/07-maintenance.md` checklist |
| Welcome/first-run app | GTK3/Python 3 (PyGObject): taskbar, mode, accent, wallpaper, drivers, Flatpak apps, cheat sheet | Shared library with quick settings; no pip dependencies |
| NVIDIA + Wi-Fi firmware install | Welcome driver page → `pkexec` whitelisted helper → apt install `nvidia-driver` / firmware packages | Needs network, reboot, and Secure Boot/MOK handling |
| zram + sysctl + fstrim | `zram-tools` 0.3.7 (zstd, 50% RAM), swappiness 180, page-cluster 0, cache pressure 50, `fstrim.timer` enabled | zram only; no preload |
| Mask unneeded services | ModemManager and cups-browsed masked; NetworkManager-wait-online disabled; e2scrub timer masked; no ssh/snmp/avahi-browsing daemons beyond what printing needs | WWAN users can re-enable ModemManager |
| Firmware + microcode + power | Explicit vendor firmware, `intel-microcode`, `amd64-microcode`, `power-profiles-daemon` 0.30 | TLP intentionally not installed (conflicts with PPD) |
| Flatpak + Flathub | `flatpak` 1.16.6 + `gnome-software-plugin-flatpak` 48.3 + system Flathub remote | No Flatpak apps preinstalled; optional installs only |
| Security-only unattended upgrades | `unattended-upgrades` 2.12, Debian security origin only, no auto-reboot | Flatpak updates remain user/store-driven |
| No testing/unstable/third-party APT | Archive areas main, non-free, non-free-firmware only; no backports; no extra repos | NVIDIA is Debian non-free, optional |
| Software | Firefox ESR 153.x, Thunar, xfce4-terminal, Mousepad, Celluloid/mpv, file-roller, screenshooter, Task Manager, Control Panel, GNOME Software + Flatpak, NetworkManager applet, Blueman | VLC/LibreOffice/GIMP offered as Flatpaks instead of base bloat |
| Reproducible | All config in git, pinned build OS, optional snapshot.debian.org pin, manifest, checksums | See §8 |

---

## 4. Budgets and the ISO problem

### 4.1 Idle RAM estimate

| Component | Expected MB |
|---|---:|
| systemd, journald, dbus, udev, core services | 80–110 |
| LightDM (greeter exits after login) | 20–35 |
| XFCE core: xfwm4, panel, desktop, session, settings, power, notifyd | 170–230 |
| Panel applets: docklike, nm-applet, Blueman, PulseAudio plugin, clock | 80–130 |
| picom + alttab | 25–50 |
| PipeWire + WirePlumber | 15–25 |
| Clipboard, UPower, miscellaneous | 15–30 |
| **Total** | **405–610** |

The upper bound is too close to 600 MB. Tuning levers, in order: do not autostart Blueman's applet on machines without a Bluetooth adapter; do not autostart clipman if unused; stop gammastep when night light is off; use xfwm4 compositor instead of picom on weak GPUs; no GNOME Software or Firefox autostart. The build will include a benchmark script and the post-build checklist will record the real number.

### 4.2 ISO size reality check

Debian's own 13.8 XFCE live ISO is **3.6 GB** because it includes an office suite and a broad application/firmware set. The < 2.5 GB target therefore depends on discipline:

- No LibreOffice, GIMP, games, extra media players, or development toolchains in the base.
- One browser (Firefox ESR), one media stack (Celluloid + mpv), one PDF viewer, one archive manager.
- Broad but not exhaustive firmware: Intel Wi-Fi/Bluetooth, Realtek, Atheros, Broadcom, MediaTek, AMD GPU, NVIDIA GSP, Intel graphics/misc, SOF audio, AMD/Intel microcode. User can install additional firmware later.
- Papirus: keep `Papirus` and `Papirus-Dark` only; delete Light/ePapirus variants in a cleanup hook.
- zstd-19 squashfs, which is close to xz size and much faster to decompress.
- Hard size gate in `build.sh`; if the first CI build exceeds 2.5 GB, trim Tier-3 firmware or fonts before touching core UX.

GitHub release assets are capped at **2 GiB per file**, while Actions artifacts allow more. If the final ISO is between 2 GiB and 2.5 GB, tagged releases will publish split `.part` files plus a reassembly script and checksums. CI artifacts remain a single ISO. This is a hosting constraint, not a distro constraint, and is documented in the README.

---

## 5. Verified package notes (Debian trixie)

These were checked against Debian's trixie package indexes and madison on 2026-12-05.

| Package | trixie version | Note |
|---|---|---|
| `live-build` | 1:20250505+deb13u1 | Build tool |
| `calamares` | 3.3.14-1 | Qt6/KF6; own branding/settings |
| `slick-greeter` | 2.0.9-1 | Package name is **not** `lightdm-slick-greeter` |
| `xfce4-docklike-plugin` | 0.4.3-1+b1 amd64 | Centered pinned/running dock |
| `xfce4-whiskermenu-plugin` | 2.9.2-1 | Start menu |
| `thunar` | 4.20.2-1+deb13u1 | Tabs/breadcrumbs/image preview, no general preview pane |
| `picom` | 12.5-1 | Compositor |
| `alttab` | 1.7.1-4 | Preview switcher fallback/test candidate |
| `zram-tools` | 0.3.7-1 | `/etc/default/zramswap`, not zram-generator |
| `power-profiles-daemon` | 0.30-1.1 | No TLP |
| `unattended-upgrades` | 2.12 | Security only |
| `flatpak` | 1.16.6-1~deb13u3 | Flathub remote |
| `gnome-software` | 48.3-2 | GTK4/libadwaita, no autostart |
| `gnome-software-plugin-flatpak` | 48.3-2 | Available |
| `firefox-esr` | 153.5.1esr-1~deb13u1 | Security updates will supersede |
| `fonts-inter` | 4.1+ds-1 | UI font |
| `gnome-themes-extra` | 3.28-4 | HighContrast GTK fallback; small |
| `papirus-icon-theme` | 20250501-1 | 187 MB installed; trim variants |
| `dmz-cursor-theme` | 0.4.5.2 | 3.5 MB installed; chosen over Bibata |
| `bibata-cursor-theme` | 2.0.6-1 | **Rejected**: ~500 MB installed |
| `firmware-linux` | 20250410-2 | Metapackage pulls only AMD graphics + misc; vendor firmware must be listed explicitly |
| `firmware-iwlwifi` | 20250410-2 | 111 MB installed |
| `firmware-atheros` | 20250410-2 | 95 MB installed |
| `firmware-mediatek` | 20250410-2 | 45 MB installed |
| `intel-microcode` | 3.20260925.1~deb13u1 | Security updates |
| `amd64-microcode` | 3.20250311.1 | Security updates |
| `qt6-gtk-platformtheme` | 6.8.2 | Calamares is Qt6; no Qt5 app is installed, so the Qt5 bridge is omitted |
| `plymouth` | 24.004.60-5 | Custom theme |
| `light-locker` | 1.8.0-3+b1 | Suspend/unlock testing required |

Flag for explicit double-check before the first build:

- `nvidia-driver` meta package and DKMS behavior on the current trixie kernel.
- Whether `slick-greeter` 2.0.9 supports every key planned in `slick-greeter.conf` (`logo`, `show-power`, etc.).
- `xfce4-docklike-plugin` 0.4.3 configuration keys and whether its hover previews behave under picom.
- `alttab` under picom: thumbnail capture, HiDPI scaling, and whether it steals Alt+Tab cleanly.
- Calamares 3.3.14 module set for Debian live: `unpackfs`, `bootloader`, `displaymanager`, `removeuser`, and post-install cleanup.
- `firmware-nvidia-graphics` vs `firmware-nvidia-gsp` dependency chain on the final build.

`papirus-folders` is **not** a Debian package; no build step may depend on it. Folder colors stay Papirus blue unless we later vendor the upstream script (not planned).

---

## 6. Service, update, and privacy policy

### Services

| Unit | State | Reason |
|---|---|---|
| `lightdm` | enabled | Display manager |
| `NetworkManager` | enabled | Networking |
| `bluetooth` | enabled | Bluetooth audio/input; applet hides when no adapter |
| `cups` | socket-activated | Printing only when used |
| `cups-browsed` | **masked** | Legacy network-printer broadcast spam; direct IPP/DNS-SD still works |
| `ModemManager` | **masked** | No WWAN UI in base; re-enable for mobile broadband |
| `avahi-daemon` | enabled | Local printer/discovery; no telemetry |
| `NetworkManager-wait-online` | disabled | Boot speed; desktop login does not need it |
| `e2scrub_all.timer` | masked | Irrelevant on typical desktop filesystems |
| `fstrim.timer` | enabled | SSD maintenance |
| `unattended-upgrades` | enabled | Security updates |
| `zramswap` | enabled | Compressed RAM swap |
| `ssh`, `snmpd`, `rsync daemon`, `cron`, `rsyslog` | not installed | No remote services or duplicate logging |
| `packagekit` | D-Bus activated | GNOME Software backend only when opened |

### Updates

- Debian security only via `unattended-upgrades`; no automatic reboot; no automatic non-security upgrades.
- Debian point-release packages are available manually in GNOME Software/apt.
- Flatpak/Flathub updates are not silently forced; the Software store notifies. A weekly Flatpak check is a possible Stage 7 option, but is not enabled by default to avoid background network/CPU.
- No custom update server, no analytics, no ping on boot.

### Privacy

- Firefox ESR: telemetry, studies, sponsored tiles, Pocket, and default-browser nag disabled; homepage/new tab blank; Debian's default search engine retained (DuckDuckGo in Debian's Firefox ESR configuration) rather than hard-coding a vendor deal.
- NetworkManager connectivity check disabled (`connectivity.uri=`) to avoid a third-party HTTP call on every connection; captive portals must be opened manually. This is a deliberate trade-off and is documented in the welcome/README.
- No weather, news, stock, or web-search widgets on the desktop.
- No crash reporter installed.

---

## 7. Windows-familiarity gaps (explicit)

These are the places where "familiar but better" cannot be literal without damaging stability or the RAM target.

1. **Snap Layouts flyout (Windows 11 hover grid).** Not available in XFCE. Aaykra delivers drag-to-edge/corner snap, half/quarter tiling, and `Super+arrow` shortcuts. If the flyout is mandatory, the correct base is KDE Plasma, not XFCE.
2. **Alt+Tab live previews.** Requires either xfwm4's compositor or the `alttab` helper. The final default is chosen after testing; a fallback is always present.
3. **Explorer preview pane.** Thunar 4.20 has an image preview side pane, not a general document/video preview pane. Nemo 6.4.5 in trixie does not yet have the preview pane added in newer Mint releases; Dolphin would pull KDE. Aaykra keeps Thunar. PDFs/images open in the viewer; this is a conscious lightweight choice.
4. **Combined pin/running taskbar buttons.** `docklike` approximates Windows 11 grouping and indicators; it is not the Windows shell.
5. **Quick settings.** A custom GTK popup replaces the Windows flyout. Network selection remains in the NetworkManager applet; the popup covers the requested toggles and sliders.
6. **Snap Assist / window layout memory.** xfwm4 remembers tile state but has no Snap Assist picker for the other half.
7. **BitLocker.** Calamares cannot resize or unlock BitLocker volumes. Windows users must decrypt or use a separate disk. This warning belongs in the installer and README.
8. **Secure Boot.** Live media can use Debian's signed shim when available. The installed system's GRUB/NVIDIA drivers are not Microsoft-signed by this project; Secure Boot may need to be disabled, or MOK enrollment used for NVIDIA. This must be tested, not assumed.
9. **Fractional scaling / HDR / VRR.** X11 limits per-monitor fractional scaling; XFCE 4.20 is not a Wayland-first desktop. Documented.
10. **Gesture parity.** Basic libinput/touchpad behavior only; no Windows precision touchpad gesture suite.
11. **Calendar flyout.** The panel clock shows time and a full-date tooltip; v1 does not reproduce the Windows calendar/notification flyout.

---

## 8. Reproducibility plan

1. **Everything in git.** `config/` contains all package lists, hooks, skel files, themes, installer config, and boot assets. `/etc/skel` is the desktop source of truth.
2. **One build OS.** The CI container is `debian:trixie`, not `ubuntu-latest`'s toolchain. The tag/digest is recorded in the build info.
3. **One `lb config`.** `config/auto/config` is the only place flags live; no ad-hoc options in CI.
4. **Pinned timestamps.** `SOURCE_DATE_EPOCH` is set from the git commit for file timestamps and ISO metadata. `--utc-time true`.
5. **Optional strict snapshot.** If `SNAPSHOT_DATE` is provided (e.g. `20261201T000000Z`), the build uses `snapshot.debian.org` for bootstrap/chroot/security so package versions cannot drift. Without it, the build is reproducible in configuration but not bit-for-bit, because trixie receives security updates; the manifest records every installed version.
6. **Manifest + checksums.** `manifest.txt` (package:version), `build-info.json` (commit, date, live-build version, ISO size, SHA-256/512), and per-file ISO checksums.
7. **No telemetry, web widgets, or background third-party downloads.** Network use is limited to Debian security updates, explicit package or store installs, and Flatpak/Flathub. Flathub's `.flatpakrepo` file is vendored and hash-checked, not fetched ad hoc during boot.

This is honest "reproducible build" practice, not a claim that two builds a month apart are byte-identical without a snapshot.

---

## 9. Licensing and asset policy

| Layer | License / source |
|---|---|
| Debian packages | Their own licences under `/usr/share/doc/*/copyright`; unmodified binaries from Debian |
| Aaykra scripts/apps | GPL-3.0-or-later (original code) |
| Aaykra documentation | GPL-3.0-or-later (original text) |
| Aaykra logo, wallpapers, boot/Plymouth/GRUB/Calamares artwork | CC BY-SA 4.0, original vector work |
| Adwaita GTK theme | LGPL-2.1-or-later (Debian package licence; overlay imports, no Microsoft assets) |
| Papirus icons | GPL-3.0 |
| DMZ cursors | GPL-2+ (Debian package) |
| Inter | SIL OFL 1.1 |
| Noto Sans / Noto CJK / Noto Color Emoji | SIL OFL 1.1 |
| JetBrains Mono | SIL OFL 1.1 |
| Calamares | GPL-3.0-or-later |
| Flathub repo metadata/key | Flathub's published metadata; attribution retained |

Rules:

- No Microsoft wallpapers, icons, sounds, fonts, logos, or "Windows 11" theme names.
- Do not call the theme "Fluent", "WhiteSur", or "Windows"; call it **Aaykra** and describe it as Windows-familiar.
- Any future third-party theme/icon asset must be pinned, licence-audited, and vendored with its licence text. The default avoids this entirely by overlaying Adwaita and using Debian-packaged icons/cursors/fonts.
- The README will state that Aaykra is independent and not affiliated with Microsoft or Debian.

---

## 10. Real-hardware test flags

QEMU cannot validate these; they go on the release checklist:

- Intel/AMD/NVIDIA GPUs: picom GLX vs xrender, tearing, suspend/resume, multi-monitor.
- Hybrid graphics laptops: NVIDIA driver install, PRIME, MOK/Secure Boot, external HDMI.
- Wi-Fi: Intel AX/BE, MediaTek, Realtek, Broadcom; missing firmware reporting.
- Bluetooth: audio (A2DP), mice/keyboards, suspend resume.
- Audio: Intel SOF laptops, microphone arrays, headphone jack switching, PipeWire/WirePlumber.
- Brightness keys and backlight control (`brightnessctl`), night light (gammastep) on X11.
- Touchpad tap-to-click/two-finger scroll, disable-while-typing.
- Printers: driverless IPP, CUPS discovery, scanning is out of scope.
- Calamares: UEFI + BIOS, NVMe, LUKS, dual-boot with Windows (BitLocker off), os-prober, GRUB theme persistence, Plymouth on installed boot.
- LightDM/slick-greeter: HiDPI, multi-monitor, lock/unlock, switch user, guest session disabled.
- Low-RAM machine (4 GB) with zram, and an SSD for the < 15 s boot measurement.
- Flatpak: portal file chooser, dark mode, audio, GPU acceleration, Flathub install/uninstall.
- Accessibility: keyboard-only navigation, 1.25/1.5 scaling, screen reader basics.

---

## 11. Stage plan

| Stage | Deliverable | Status |
|---|---|---|
| **1** | This plan, design system, full repository/config tree | **Now** |
| 2 | `LICENSE`, `config/branding.conf`, `config/auto/*`, `config/archives`, package lists, `build.sh`, `test.sh`, `.github/workflows/build-iso.yml`, `.gitignore` | Next |
| 3 | Original logo/wallpapers, GTK overlay, xfwm4 theme, panel layouts, xfconf/dotfiles, picom/alttab, terminal and Firefox defaults, `aaykra-theme`, `aaykra-panel-layout` | Pending |
| 4 | Welcome app, quick settings, driver helper + polkit, desktop entries, cheat sheet | Pending |
| 5 | Calamares settings/modules/branding/slideshow + post-install cleanup, including live/installer package purge | Pending |
| 6 | Plymouth, GRUB, syslinux, LightDM/slick-greeter, lock screen, live autologin/install flow | Pending |
| 7 | Optimization hooks, service masking, zram/sysctl/fstrim, Flatpak/Flathub, unattended-upgrades, cleanup, manifest | Pending |
| 8 | README, post-build checklist, QEMU test harness, CI hardening, licensing notices, first build/release | Pending |

Each stage will provide complete file contents. No placeholder "..." in delivered files. No local ISO build is performed; only static validation (shellcheck, Python compile, XML/JSON/YAML parsing) until GitHub Actions builds the image.

---

## 12. Defaults chosen for ambiguous choices

| Ambiguity | Default | Why |
|---|---|---|
| Distro name | **Aaykra** | Taken from the workspace; centralized in `branding.conf` |
| Base | Debian 13.8 trixie | Current stable on 2026-12-05 |
| Desktop | XFCE | Lightest path to the 600 MB target |
| Taskbar default | Bottom, centered | Windows 11-familiar; left and top variants included |
| File manager | Thunar | Light, GTK3, tabs/breadcrumbs; preview limitation documented |
| Media player | Celluloid + mpv | GTK3-consistent and much lighter than VLC |
| Software store | GNOME Software + Flatpak plugin | Only mature Flatpak store in Debian; no autostart |
| Power | power-profiles-daemon | Simple, integrated; no TLP conflict |
| Compositor | picom default, xfwm4 fallback preset | Matches requested rounded corners; previews via alttab |
| Secure Boot | Live best-effort signed shim; installed documented MOK/off | Project cannot obtain Microsoft-signed custom binaries |
| NVIDIA | Not preinstalled; welcome app opt-in | Licensing, ISO size, and hardware-specific risk |
| URLs | `https://github.com/aaykra-os/aaykra` provisional project URL in branding | Centralized so a canonical domain can replace it later |
| Release asset > 2 GiB | Split parts + reassembly script | GitHub release per-file cap |
