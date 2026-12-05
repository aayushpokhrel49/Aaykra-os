# Security Policy

## Reporting Security Vulnerabilities

**Do not report security vulnerabilities via public GitHub issues.**

Instead, email security@aaykra.example.com (replace with actual address) or use GitHub's private vulnerability reporting feature.

Include:
- Description of the vulnerability
- Steps to reproduce
- Potential impact
- Suggested fix (if any)

We aim to acknowledge within 48 hours and provide a fix timeline within 7 days.

## Live-Session Threat Model

### Assumptions

- Live session runs as user `aaykra` (UID 1000)
- User has passwordless sudo **only** for `/usr/bin/calamares` (via `/etc/sudoers.d/90-aaykra-live`)
- No persistent storage unless user mounts disks manually
- Network access via NetworkManager (user-controlled)
- No background services with elevated privileges except system daemons

### Attack Surface

| Component | Risk | Mitigation |
|-----------|------|------------|
| Live user | Local privilege escalation | Minimal sudo scope; no password |
| Calamares installer | Root code execution | Runs via pkexec; scoped policy; removed post-install |
| NetworkManager | Network-based attacks | Connectivity check disabled; MAC randomization |
| Flatpak/Flathub | Supply chain | User-initiated installs only; sandboxed |
| Bootloaders | Evil maid / boot tampering | Secure Boot best-effort; GRUB password not set |
| Autologin | Physical access | Live only; removed by `aaykra-postinstall` |

### Data Handling

- **No telemetry**: No background network connections, no crash reporters, no usage tracking
- **No persistent user data**: Live session is ephemeral; installed system starts fresh
- **Debian security updates**: Automatic via `unattended-upgrades` (security origin only)
- **Flatpak updates**: User-initiated via Software store

## Secure Boot

### Current Status

- **Best-effort signed shim/GRUB chain**
- Shim: `shim-signed` (Debian)
- GRUB: `grub-efi-amd64-signed` (Debian)
- MOK enrolment may be required on first boot

### Limitations

- Not all hardware tested
- Self-signed keys not supported (uses Debian keys)
- Secure Boot validation not enforced in CI (requires hardware)

### User Guidance

1. Boot ISO with Secure Boot enabled
2. If MOK prompt appears, enrol key and continue
3. If boot fails, disable Secure Boot in firmware as fallback
4. Report hardware-specific issues

## MOK (Machine Owner Key) Enrolment

### First Boot

If Secure Boot is enabled and Debian's shim is not recognised:
1. System boots into MOK Manager (blue screen)
2. Select "Enrol MOK" → "Continue" → "Yes"
3. Enter password (set during enrolment)
4. Reboot

### Verification

```bash
mokutil --list-enrolled
```

## Known Security Gaps

| Gap | Status | Planned |
|-----|--------|---------|
| GRUB password | Not set | Optional in Welcome |
| Encrypted /boot | Not supported | Future |
| TPM2 integration | Not implemented | Future |
| Secure Boot in CI | Not tested | Requires hardware |
| AppArmor profiles | Default only | Harden key apps |
| Kernel hardening | Debian defaults | Consider `linux-hardened` |

## Hardening Applied

### Kernel Parameters (via GRUB)

- `slub_debug=P` (optional, not default)
- `page_poison=1` (optional)
- `vsyscall=none` (default in trixie)

### Userspace

- `unattended-upgrades`: security origin only, no auto-reboot
- `systemd`: `NoNewPrivileges=yes` for services where possible
- `Flatpak`: sandboxed by default
- `Firefox ESR`: telemetry, studies, Pocket, sponsored tiles disabled

### Network

- NetworkManager connectivity check disabled
- Wi-Fi MAC randomization enabled
- Avahi mDNS limited to local discovery
- No listening services by default (CUPS socket-activated)

### Filesystem

- `noatime` mount option
- `zram` with zstd compression
- `fstrim.timer` enabled for SSD

## Security Updates

### Debian Packages

- `unattended-upgrades` configured for `origin=Debian,codename=trixie,label=Debian-Security`
- Runs daily via systemd timer
- No automatic reboot
- Logs in `/var/log/unattended-upgrades/`

### Flatpak

- Flathub remote configured system-wide
- Updates user-initiated via Software store
- No automatic background updates

### Kernel

- Updated via Debian security (linux-image-amd64)
- Requires reboot to activate
- `linux-headers-amd64` installed for DKMS (NVIDIA)

## Incident Response

### Compromise Indicators

- Unexpected network connections (`ss -tulpn`)
- Modified system files (`dpkg --verify`)
- Unknown processes as root
- Unauthorized sudoers entries

### Recovery

1. Boot from known-good Aaykra ISO
2. Mount installed system
3. Verify package integrity: `dpkg --verify`
4. Check logs: `journalctl -b -1`
5. Reinstall if rootkit suspected

## Contact

- **Security email**: security@aaykra.example.com
- **PGP key**: (add if available)
- **GitHub Security Advisories**: Used for public disclosure after fix