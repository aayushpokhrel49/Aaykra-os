# Aaykra Test Documentation

This directory contains the QEMU harness and test documentation for Aaykra ISO verification.

## What Can Be Proven Statically

Run `./test.sh --static` for all static checks:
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

## What Can Be Proven in QEMU

Run `./test.sh --qemu out/aaykra-1.0-amd64.iso`:

### BIOS Boot
- GRUB menu appears with Aaykra theme
- "Start Aaykra (Live)" boots to XFCE desktop
- "Start Aaykra (Safe Graphics)" boots with nomodeset
- "Install Aaykra" launches Calamares
- "Verify Medium" runs integrity check

### UEFI Boot
- GRUB menu appears with Aaykra theme
- Same entries as BIOS, using grub-efi
- Secure Boot: shim → GRUB chain loads

### Live Session
- Auto-login as `aaykra` (no password)
- XFCE desktop with bottom-centered panel
- Whisker menu opens on Super key
- System tray: nm-applet, blueman, pulseaudio, power-manager, clock
- Quick Settings (Super+A) opens anchored popup
- Terminal (Super+E), Files (Super+E), Lock (Super+L)
- Alt+Tab shows window previews (picom+alttab)
- Window snapping: Super+Left/Right/Up/Down
- Screenshots: Print, Ctrl+Print, Super+Shift+S

### Install Flow
- Calamares launches from "Install Aaykra" or `aaykra-install`
- Language, keyboard, disk, user, summary steps
- Partition: erase disk with confirmation, LUKS option
- User: sudo, audio, video, plugdev, netdev, bluetooth, lpadmin groups
- Bootloader: UEFI shim on UEFI; GRUB on BIOS
- Post-install: `aaykra-postinstall` runs in target
- Reboot to installed system (no live autologin)

### Output
- Serial console capture
- Screenshots at key steps
- Boot time measurement (systemd-analyze)

## What Requires Real Hardware

QEMU cannot validate:

| Area | Reason |
|------|--------|
| picom on real GPUs | Software rendering vs hardware acceleration |
| Wi-Fi firmware | No physical radios in QEMU |
| Bluetooth audio | No Bluetooth controller |
| Suspend/resume | Requires ACPI hardware |
| Printer discovery | No USB/IPP printers |
| Secure Boot MOK enrolment | Requires UEFI firmware with MOK support |
| HiDPI fractional scaling | Requires high-DPI display |
| NVIDIA/AMD GPU drivers | Requires physical GPU |
| Audio jack switching | Requires physical jack detection |
| Microphone arrays | Requires physical microphone |
| Thermal/power management | Requires laptop hardware |

These stay on the real-hardware checklist in `docs/05-testing.md` and are not claimed by CI.

## Test Harness

### Structure

```
tests/
├── README.md              # This file
└── qemu/
    ├── lib.sh             # OVMF discovery, disk images, networking, timeout cleanup
    ├── run-live.sh        # Boot live ISO in BIOS and UEFI; collect serial and screenshot
    └── run-install.sh     # Guided Calamares install run; leaves qcow2 for first-boot inspection
```

### lib.sh Functions

```bash
# OVMF firmware discovery
find_ovmf() { ... }

# Create disk image
create_disk_image() { ... }

# Run QEMU with timeout cleanup
run_qemu() { ... }

# Wait for SSH/serial
wait_for_ssh() { ... }
```

### run-live.sh

```bash
./run-live.sh out/aaykra-1.0-amd64.iso
```

- Boots in BIOS and UEFI modes
- Captures serial output
- Takes screenshot at desktop
- Verifies key services running

### run-install.sh

```bash
./run-install.sh out/aaykra-1.0-amd64.iso
```

- Runs guided Calamares install
- Leaves `install.qcow2` for first-boot inspection
- Verifies post-install cleanup (`aaykra-postinstall`)

## CI Integration

GitHub Actions workflow (`.github/workflows/build-iso.yml`):

- **static**: Runs on every push/PR (no QEMU)
- **build**: Runs on push/tag/dispatch, produces ISO artifact
- **release**: On tag push, splits ISO, creates GitHub Release

QEMU tests are **not** run in CI (no nested virtualization, no hardware access). They are manual verification steps documented here.

## Running Tests Locally

### Prerequisites

```bash
sudo apt-get install qemu-system-x86 qemu-utils ovmf ovmf-ia32
```

### Run All Tests

```bash
# Static only
./test.sh --static

# QEMU live boot (BIOS + UEFI)
./test.sh --qemu out/aaykra-1.0-amd64.iso

# QEMU install flow
./tests/qemu/run-install.sh out/aaykra-1.0-amd64.iso
```

## Target Measurements

| Metric | Target | Measurement |
|--------|--------|-------------|
| Installed idle RAM | < 600 MB | `free -m` after login |
| ISO size | < 2.5 GB | `ls -lh out/*.iso` |
| SSD boot to desktop | < 15 s | `systemd-analyze` + stopwatch from GRUB |
| BIOS boot | < 10 s | GRUB → desktop |
| UEFI boot | < 10 s | shim → GRUB → desktop |
| Install time | < 5 min | Calamares start → reboot |

Record measurements in `docs/05-testing.md` with hardware details.

## Known QEMU Limitations

- No KVM acceleration on GitHub Actions (nested virt disabled)
- Use `-accel tcg` (slow) or skip QEMU in CI
- OVMF firmware path varies by distribution
- UEFI Secure Boot requires OVMF with enrolled keys
- No audio output capture
- Screenshots require `-display gtk` or `-vnc`

## Contributing Tests

1. Add test case to appropriate `run-*.sh`
2. Update this README with new test description
3. Document any new hardware requirements
3. Ensure cleanup on timeout/failure (`trap` handlers in lib.sh)