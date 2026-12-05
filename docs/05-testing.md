# Testing Documentation

This document describes the testing strategy, matrices, and target measurements for Aaykra.

## Testing Levels

| Level | Scope | Automation | Frequency |
|-------|-------|------------|-----------|
| **Static** | Syntax, policy, branding, packages | CI (every push/PR) | Every commit |
| **QEMU Live** | BIOS/UEFI boot, live desktop, services | Manual / on-demand | Pre-release |
| **QEMU Install** | Calamares flow, post-install cleanup | Manual / on-demand | Pre-release |
| **Real Hardware** | Wi-Fi, BT, GPU, suspend, Secure Boot, HiDPI | Manual | Per release + hardware changes |

## Static Testing (CI)

Run: `./test.sh --static`

### Checks

| Check | Tool | Files |
|-------|------|-------|
| Shell syntax | `bash -n` | `*.sh`, `config/auto/*` |
| Python syntax | `ast.parse` | `scripts/render-branding.py` |
| JSON/UTF-8/LF | `json.load` + scan | All non-binary |
| YAML | `yaml.safe_load` | `.github/workflows/*.yml`, `.github/dependabot.yml` |
| XML/desktop/QML | `xmllint` / `desktop-file-validate` / custom | `.xml`, `.desktop`, `.qml` |
| Branding tokens | `render-branding.py --check` | `config/branding.conf`, templates |
| Package lists | custom parser | `config/package-lists/*.list.chroot` |
| Repo policy | grep | `config/archives/` |
| `lb config` placement | grep | `build.sh`, `config/auto/*` |
| Suite policy | grep | package lists, `config/auto/config` |
| Licence audit | custom | `LICENSE`, `assets/LICENSE` |
| Asset drift | `render-assets.sh --check` | `assets/`, generated files |
| defaults/xfconf alignment | Python XML/JSON | `defaults.json`, `aaykra.xml` |

### Package Verification

Run: `scripts/verify-packages.sh` (in trixie container)

- Queries `https://api.ftp-master.debian.org/madison` for each package
- Verifies existence in `trixie` suite for `amd64` or `all` architecture
- Fails on any missing package

## QEMU Testing

### Prerequisites

```bash
sudo apt-get install qemu-system-x86 qemu-utils ovmf
```

### Live Boot Test

```bash
./test.sh --qemu out/aaykra-1.0-amd64.iso
```

Runs `tests/qemu/run-live.sh`:

1. **BIOS boot**: GRUB → live desktop
2. **UEFI boot**: shim → GRUB → live desktop
3. Captures serial output
4. Screenshots at desktop
4. Verifies:
   - Auto-login as `aaykra`
   - XFCE panel (bottom-center)
   - Services: NetworkManager, bluetooth, lightdm, zramswap, fstrim.timer
   - Compositor: picom running
   - Quick Settings (Super+A)
   - Alt+Tab previews

### Install Flow Test

```bash
./tests/qemu/run-install.sh out/aaykra-1.0-amd64.iso
```

Runs `tests/qemu/run-install.sh`:

1. Boots live ISO
2. Launches Calamares via "Install Aaykra"
4. Completes guided install (auto-partition, user, locale)
4. Verifies `aaykra-postinstall` runs in target
4. Reboots to installed system (greeter, no autologin)
4. Leaves `install.qcow2` for first-boot inspection

### Expected Results

| Test | Pass Criteria |
|------|---------------|
| BIOS boot | GRUB menu → XFCE desktop in < 60s |
| UEFI boot | shim → GRUB → XFCE desktop in < 60s |
| Auto-login | `whoami` = `aaykra` |
| Panel | Bottom-centered, Whisker, systray, clock |
| Compositor | `pgrep picom` succeeds |
| Quick Settings | Super+A opens popup |
| Alt+Tab | Previews visible (picom+alttab) |
| Install | Calamares completes, reboot to greeter |
| Post-install | No `aaykra-install` desktop, no live autologin |

## Real Hardware Testing

### Test Matrix

| Hardware | Wi-Fi | Bluetooth | GPU | Audio | Suspend | Secure Boot | HiDPI |
|----------|-------|-----------|-----|-------|---------|-------------|-------|
| Intel laptop (AX200) | ☐ | ☐ | iGPU | ☐ | ☐ | ☐ | ☐ |
| AMD laptop (Ryzen 6000) | ☐ | ☐ | RDNA2 | ☐ | ☐ | ☐ | ☐ |
| NVIDIA laptop (RTX 30/40) | ☐ | ☐ | dGPU | ☐ | ☐ | ☐ | ☐ |
| Desktop (Intel + NVIDIA) | ☐ | ☐ | dGPU | ☐ | N/A | ☐ | ☐ |
| Raspberry Pi 4 | N/A | N/A | VC6 | ☐ | N/A | N/A | ☐ |
| Intel NUC | ☐ | ☐ | iGPU | ☐ | N/A | ☐ | ☐ |

### Test Procedures

#### Wi-Fi

1. Boot live ISO
2. Open Quick Settings (Super+A) → Wi-Fi
3. Scan for networks, connect to WPA2/WPA3
4. Verify `ping 8.8.8.8` works
5. Test reconnect after suspend

#### Bluetooth

1. Open Quick Settings → Bluetooth
2. Pair with phone/headphones
3. Test audio routing (A2DP)
4. Test file transfer (OBEX)

#### GPU Drivers

1. Boot live ISO
2. Run `lspci -k | grep -A3 VGA`
4. For NVIDIA: Run Welcome → Drivers → Install NVIDIA
4. Reboot, verify `nvidia-smi` works
4. For AMD/Intel: Verify `glxinfo | grep "OpenGL renderer"`

#### Audio

1. Play test file in Celluloid
2. Test volume keys (XF86AudioRaiseVolume/LowerVolume/Mute)
3. Test headphone jack switching
4. Test Bluetooth A2DP

#### Suspend/Resume

1. Close lid or `systemctl suspend`
2. Open lid / press power key
3. Verify desktop returns, network reconnects
4. Check `journalctl -b -1 | grep -i suspend`

#### Secure Boot

1. Enable Secure Boot in firmware
2. Boot ISO
3. If MOK prompt: enrol key, reboot
4. Verify `mokutil --sb-state` = enabled
4. Verify `mokutil --list-enrolled` shows Debian keys

#### HiDPI

1. Set display scaling to 150% or 200% in Control Panel → Display
2. Log out/in
3. Verify text/icons scale correctly
4. Check Firefox, Terminal, Thunar, GTK3/4 apps

### Recording Results

Document in `docs/05-testing.md` with:

```markdown
## Hardware: <model> (<CPU>, <GPU>, <Wi-Fi>, <BT>)

| Test | Result | Notes |
|------|--------|-------|
| BIOS boot | PASS/FAIL | |
| UEFI boot | PASS/FAIL | |
| Wi-Fi | PASS/FAIL | WPA3, reconnect after suspend |
| Bluetooth | PASS/FAIL | Audio, file transfer |
| GPU (NVIDIA) | PASS/FAIL | Driver version |
| Audio | PASS/FAIL | Jack, Bluetooth |
| Suspend/Resume | PASS/FAIL | Wake time |
| Secure Boot | PASS/FAIL | MOK enrolment |
| HiDPI (200%) | PASS/FAIL | Scaling quality |
```

## Target Measurements

| Metric | Target | Measurement Method |
|--------|--------|-------------------|
| Installed idle RAM | < 600 MB | `free -m` after login, no apps |
| ISO size | < 2.5 GB | `ls -lh out/*.iso` |
| SSD boot to desktop | < 15 s | `systemd-analyze` + stopwatch from GRUB |
| BIOS boot | < 10 s | GRUB selection → usable panel |
| UEFI boot | < 10 s | shim → GRUB → desktop |
| Install time | < 5 min | Calamares start → reboot prompt |
| Live boot (BIOS) | < 30 s | GRUB → desktop |
| Live boot (UEFI) | < 30 s | shim → GRUB → desktop |

### Recording

```markdown
## Boot Measurements: <hardware> (<SSD model>)

| Metric | Result |
|--------|--------|
| Idle RAM | XX MB |
| ISO size | XX GB |
| BIOS boot | XX s |
| UEFI boot | XX s |
| Install time | XX min YY s |
```

## Known Test Failures

| Test | Status | Reason |
|------|--------|--------|
| QEMU UEFI Secure Boot | SKIP | Requires OVMF with enrolled keys |
| HiDPI fractional scaling | FAIL | Not configured |
| NVIDIA driver install | UNTESTED | Requires hardware |
| Suspend on AMD | UNTESTED | Requires hardware |
| Printer discovery | SKIP | No test printer |

## Regression Testing

Before each release:

1. Run full static suite: `./test.sh --static`
2. Build ISO: `./build.sh` (in trixie container)
3. QEMU live boot (BIOS + UEFI)
4. QEMU install flow
4. If hardware available: run hardware matrix
4. Record all measurements
4. Compare to previous release
4. Document regressions

## Release Gate

Release is blocked if:

- Static validation fails
- QEMU live boot fails (BIOS or UEFI)
- QEMU install flow fails
- ISO size > 2.5 GB
- Idle RAM > 600 MB (on test hardware)
- Any new static check failure