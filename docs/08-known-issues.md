# Known Issues

This document tracks known limitations, gaps, and workarounds for Aaykra 1.0 "Aurora".

## Windows Familiarity Gaps

### No Snap Layouts Flyout (Win+Z)

| Issue | Windows has a hover flyout showing layout options when hovering over maximize button or pressing Win+Z. Aaykra has no equivalent. |
|-------|----------------------------------------------------------------------------------------------------------------------------------|
| Impact | Users cannot discover or select snap layouts visually. |
| Workaround | Use keyboard shortcuts: Super+Left/Right (half), Super+Up/Down (maximize/restore), Super+Shift+Left/Right (move to monitor). |
| Status | Not planned for v1. Requires xfwm4 patch or custom overlay. |
| Priority | Medium |

### No General Explorer Preview Pane

| Issue | Windows Explorer has a preview pane (Alt+P) showing file contents. Thunar has image preview but no general preview pane for text, PDF, etc. |
|-------|----------------------------------------------------------------------------------------------------------------------------------|
| Impact | Users cannot quickly preview documents without opening them. |
| Workaround | Use `ristretto` for images, `atril` for PDFs, `mousepad` for text. Quick Settings → Files opens Thunar. |
| Status | Not planned for v1. Thunar upstream feature request exists. |
| Priority | Low |

### No Calendar Flyout from Panel Clock

| Issue | Windows 10/11 shows calendar/notification flyout when clicking taskbar clock. XFCE clock only shows tooltip with full date. |
|-------|--------------------------------------------------------------------------------------------------------------------------|
| Impact | Users cannot quickly check calendar or notifications from panel. |
| Workaround | Use `orage` (calendar app) or `gnome-calendar` via Flatpak. Notifications via `xfce4-notifyd` (top-right). |
| Status | Not planned for v1. Requires xfce4-panel plugin or custom widget. |
| Priority | Medium |

### No Windows 11 Snap Assist Picker

| Issue | Windows 11 shows thumbnails of other windows when snapping one window, allowing quick side-by-side selection. |
|-------|----------------------------------------------------------------------------------------------------------------|
| Impact | Multi-window tiling requires manual arrangement. |
| Workaround | Use Super+arrows to tile, then Super+Tab to switch focus. |
| Status | Not planned. Requires xfwm4/compositor integration. |
| Priority | Low |

## Compositor & Alt+Tab

### Alt+Tab Previews Require picom+alttab

| Issue | Window preview thumbnails in Alt+Tab only work with `picom` + `alttab` daemon. xfwm4 native cycle has no previews. |
|-------|-------------------------------------------------------------------------------------------------------------------|
| Impact | If picom crashes or is disabled, Alt+Tab falls back to text-only cycle. |
| Workaround | Default is picom+alttab. Fallback: Super+Tab uses xfwm4 native cycle. Restart picom: `aaykra-compositor picom`. |
| Status | Known limitation. xfwm4 native previews are unstable in testing. |
| Priority | High (monitor) |

### Picom on Real GPUs Untested

| Issue | Picom with GLX backend may have issues on certain GPUs (NVIDIA proprietary, older AMD, Intel). |
|-------|--------------------------------------------------------------------------------------------------|
| Impact | Tearing, flickering, or crashes on some hardware. |
| Workaround | Fallback to xfwm4 native compositor: `aaykra-compositor xfwm4`. |
| Status | Needs real-hardware testing. Documented in testing matrix. |
| Priority | High |

### alttab Daemon Stability

| Issue | `alttab` daemon may crash or leak memory over long sessions. |
|-------|----------------------------------------------------------------|
| Impact | Alt+Tab previews stop working until daemon restarts. |
| Workaround | `pkill alttab && alttab -d 2 -w 0 -h 0 -fg '#ffffff' -bg '#1e293b' -frame '#3b82f6' -t 160 -r 12 -i 0.15 &` |
| Status | Upstream issue. Monitor for updates. |
| Priority | Medium |

## Secure Boot

### MOK Enrolment Untested on All Hardware

| Issue | Secure Boot shim/GRUB chain uses Debian keys. MOK enrolment flow works in QEMU but untested on physical hardware variety. |
|-------|--------------------------------------------------------------------------------------------------------------------------|
| Impact | Some firmware may not prompt for MOK enrolment, or may reject Debian keys. |
| Workaround | Disable Secure Boot in firmware if boot fails. |
| Status | Needs real-hardware testing across vendors (Dell, Lenovo, HP, ASUS, custom). |
| Priority | High |

### Self-Signed Keys Not Supported

| Issue | Only Debian's Microsoft-signed shim is used. Custom keys for Secure Boot not supported. |
|-------|------------------------------------------------------------------------------------------|
| Impact | Users cannot enroll their own keys for custom kernels. |
| Workaround | Disable Secure Boot for custom kernels. |
| Status | By design (uses Debian's trusted chain). |
| Priority | Won't fix |

## HiDPI / Fractional Scaling

### No Fractional Scaling Support

| Issue | XFCE 4.20 / GTK 3/4 support integer scaling only (100%, 200%, 300%). Fractional (125%, 150%, 175%) not supported. |
|-------|----------------------------------------------------------------------------------------------------------------------|
| Impact | On 150% displays, UI is either too small (100%) or too large (200%). |
| Workaround | Use 200% with larger font size, or 100% with larger font. Firefox: `layout.css.devPixelsPerPx` in `about:config`. |
| Status | Upstream GTK/XFCE limitation. GTK4 fractional scaling experimental. |
| Priority | Medium |

### Xfwm4 Titlebar Scaling

| Issue | At 200% scaling, xfwm4 titlebar buttons may not scale correctly with custom theme. |
|-------|------------------------------------------------------------------------------------|
| Impact | Window controls appear too small or misaligned. |
| Workaround | Use integer scaling only. Theme XPM assets are fixed-size. |
| Status | Theme would need scalable SVG assets for full HiDPI. |
| Priority | Low |

## Hardware Support

### NVIDIA Driver Installation

| Issue | One-click NVIDIA install via Welcome app works for most GPUs, but Optimus/prime offload not configured. |
|-------|-----------------------------------------------------------------------------------------------------------|
| Impact | Laptops with hybrid graphics may not switch correctly. |
| Workaround | Manual `nvidia-xconfig` or use `optimus-manager` (Flatpak). |
| Status | Welcome app installs `nvidia-driver` + `nvidia-driver-libs:i386`. Optimus config not included. |
| Priority | Medium |

### Wi-Fi Firmware Coverage

| Issue | Firmware packages cover most common chips (Intel, Realtek, Broadcom, MediaTek, Atheros, Qualcomm), but newer chips may be missing. |
|-------|-------------------------------------------------------------------------------------------------------------------------------|
| Impact | Very new laptops may have no Wi-Fi out of the box. |
| Workaround | Wired connection, then `apt install firmware-<chip>` if available in backports. |
| Status | Firmware packages updated with Debian trixie. Monitor for new hardware. |
| Priority | Medium |

### Bluetooth Audio (A2DP)

| Issue | Bluetooth headphones work but may require manual profile selection (A2DP vs HSP/HFP). |
|-------|----------------------------------------------------------------------------------------|
| Impact | Microphone may not work with high-quality audio simultaneously. |
| Workaround | Blueman → Device → Audio Profile → A2DP Sink. |
| Status | PulseAudio/PipeWire limitation. |
| Priority | Low |

### Printer Discovery

| Issue | CUPS + Avahi discovers IPP/IPPS printers, but legacy CUPS browsing (`cups-browsed`) is masked. |
|-------|---------------------------------------------------------------------------------------------------|
| Impact | Some older network printers may not appear automatically. |
| Workaround | Add printer manually via `http://localhost:631` or `system-config-printer`. |
| Status | By design (cups-browsed is legacy spam). |
| Priority | Low |

## Power Management

### No TLP

| Issue | TLP not installed; `power-profiles-daemon` is the sole power policy owner. |
|-------|----------------------------------------------------------------------------|
| Impact | Advanced battery tuning (charge thresholds, CPU scaling) not available. |
| Workaround | Install `tlp` manually (conflicts with power-profiles-daemon). |
| Status | By design (single policy owner). |
| Priority | Low |

### Suspend/Resume Reliability

| Issue | Suspend/resume depends on hardware ACPI implementation. Not all laptops resume correctly. |
|-------|--------------------------------------------------------------------------------------------|
| Impact | System may not wake, or wake with broken Wi-Fi/GPU. |
| Workaround | Test on target hardware. Disable problematic modules in `/etc/modprobe.d/`. |
| Status | Hardware-dependent. Document in testing matrix. |
| Priority | High (per hardware) |

## Application Compatibility

### Flatpak Permissions

| Issue | Flatpak apps run sandboxed; some need manual permission grants (filesystem, camera, microphone). |
|-------|--------------------------------------------------------------------------------------------------|
| Impact | Apps may fail silently or prompt for permissions. |
| Workaround | Use `flatpak permission-set` or `flatpak override --filesystem=home`. |
| Status | Flatpak design. Document in Welcome app. |
| Priority | Low |

### Firefox ESR Extensions

| Issue | Firefox ESR may not support latest WebExtensions APIs. Some extensions require Firefox Stable. |
|-------|-------------------------------------------------------------------------------------------------|
| Impact | Some extensions unavailable or outdated. |
| Workaround | Install Firefox Stable via Flatpak (`org.mozilla.firefox`). |
| Status | By design (ESR for stability). |
| Priority | Low |

### GTK4/Libadwaita Apps

| Issue | Some GTK4 apps (GNOME Software, etc.) may not fully respect Aaykra theme overlay. |
|-------|-----------------------------------------------------------------------------------|
| Impact | Inconsistent appearance (colors, rounding) in GTK4 apps. |
| Workaround | Theme overlay includes GTK4 CSS. Report specific app issues. |
| Status | Ongoing refinement. |
| Priority | Medium |

## Localization

### Limited Locale Support

| Issue | Live ISO only includes `en_US.UTF-8` locale. Other locales generated at install time. |
|-------|---------------------------------------------------------------------------------------|
| Impact | Live session only in English. Installed system supports chosen locale. |
| Workaround | Install with desired locale, or run `dpkg-reconfigure locales` post-install. |
| Status | By design (ISO size). |
| Priority | Low |

### Keyboard Layouts

| Issue | Live session defaults to US keyboard. Other layouts selectable at install. |
|-------|----------------------------------------------------------------------------|
| Impact | Non-US users must change layout in live session via `setxkbmap` or installer. |
| Workaround | `setxkbmap <layout>` in terminal. |
| Status | By design. |
| Priority | Low |

## Build & Reproducibility

### Snapshot Date Required for Reproducibility

| Issue | Without `SNAPSHOT_DATE`, build uses live Debian mirrors → different packages each build. |
|-------|-------------------------------------------------------------------------------------------|
| Impact | ISO checksums differ between builds without snapshot pinning. |
| Workaround | Always use `SNAPSHOT_DATE=YYYYMMDDTHHMMSSZ` for reproducible builds. |
| Status | By design. Documented in `docs/04-build.md`. |
| Priority | N/A (by design) |

### GitHub Actions Cache

| Issue | GitHub Actions caches apt packages but trixie updates invalidate cache. |
|-------|-------------------------------------------------------------------------|
| Impact | CI build time varies. |
| Workaround | `SNAPSHOT_DATE` pins archive; cache hits when date unchanged. |
| Status | By design. |
| Priority | Low |

## Documentation Gaps

| Gap | Status |
|-----|--------|
| QEMU harness not implemented | Stage 8 placeholder |
| Real hardware test results | Pending |
| Secure Boot MOK guide | Partial |
| NVIDIA Optimus guide | Missing |
| HiDPI workaround guide | Missing |

## Reporting New Issues

Please report new issues at: https://github.com/aaykra-os/aaykra/issues

Use the "bug" label and include:
- Aaykra version (`cat /etc/os-release`)
- Hardware details (`lspci`, `lscpu`, `lsusb`)
- Steps to reproduce
- Expected vs actual behavior
- Logs (`journalctl -b`, `dmesg`, `~/.xsession-errors`)