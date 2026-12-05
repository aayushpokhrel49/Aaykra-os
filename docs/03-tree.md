# Aaykra 1.0 repository tree

**Status:** Stage 1 of 8. This is the complete planned source inventory, not a build log.
**Date:** 2026-12-05
**Companions:** [`01-plan.md`](01-plan.md), [`02-design-system.md`](02-design-system.md)

The tree below is the contract for every later stage: if a later file is not represented here, either this document gets amended in the same change or the file does not belong in the image. No ISO is built locally. `build.sh` is designed to run only inside the privileged Debian trixie CI container.

---

## 1. How to read the tree

- Paths are relative to the repository root, `Aaykra-os/`.
- Unmarked files are tracked source files.
- `[R]` marks a text template containing `@AAYKRA_*@` tokens. `scripts/render-branding.py` expands it in the disposable build copy, never in the tracked source tree.
- `[G]` marks a file or directory generated during the build or in a chroot hook. It is reproducible from tracked source, not committed.
- `[B]` marks a CI/build artifact. It is ignored by git.
- `[L]` marks live-only material. It is present in the squashfs but removed from the installed target by the Calamares post-install job.
- `[O]` marks a deliberate override of a Debian-packaged file. Each override is a small, reviewable desktop entry or config fragment, not a fork of the package.
- Brace expressions such as `spinner-{00..23}.png` and `title-{1,2,3,4,5}` are exact enumerations. They are not wildcard placeholders.

Three rules make the layout safe:

1. **The source tree is immutable during a build.** `build.sh` copies `config/` into `build/live/config/`, renders branding tokens there, and runs live-build from `build/live/`. `lb clean --purge` can therefore never delete a tracked asset.
2. **`config/auto/config` is the only place `lb config` flags live.** `build.sh` does not add build options. CI does not add build options.
3. **No extra APT source exists.** `config/archives/` intentionally contains only a policy README. Debian main, non-free, and non-free-firmware are configured by `config/auto/config`; Flathub is not an APT source. This prevents a future drive-by repository from silently entering the image.

### 1.1 Why `assets/` and `config/` are separate

`assets/` owns editable original art: SVG marks, wallpaper fields, boot illustrations, and icon source. `config/includes.chroot/` owns the exact files that enter the image. `scripts/render-assets.sh` deterministically renders the committed PNG/JPEG/XPM derivatives from `assets/` into `config/`. Keeping both makes the licence provenance obvious and lets a reviewer diff a rendered asset independently of its vector source.

### 1.2 Why live-only files are tracked

Autologin, the live user's scoped installer rule, the live desktop shortcut, and the installer launcher must exist in the squashfs. They are deliberately not hidden behind a second ISO. Calamares calls `aaykra-postinstall` inside the target; that script removes or neutralises every `[L]` item. This is simpler and more testable than maintaining a separate installed-system package set.

### 1.3 Runtime user state

The repository ships defaults through `/etc/skel` and `/etc/xdg`. Runtime state written after first login lives only in the user's home or in xfconf:

- `~/.config/xfce4/xfconf/xfce-perchannel-xml/aaykra.xml` holds mode, accent, panel choice, compositor preset, and wallpaper pairing.
- `~/.config/xfce4/terminal/terminalrc` receives the generated terminal palette.
- `~/.config/gtk-3.0/gtk.css` and `~/.config/gtk-4.0/gtk.css` receive the current accent overlay.
- `~/.config/aaykra/welcome-seen` suppresses repeat first-run pages.

Those are not tracked files. Their defaults and writers are.

---

## 2. Repository tree

### 2.1 Root, CI, and delivery

```text
Aaykra-os/
├── .editorconfig                         UTF-8, LF, 4-space shell/Python, 2-space YAML/XML
├── .gitattributes                        LF for text; binary for JPEG/PNG/XPM/ISO/parts
├── .gitignore                            /build/, /out/, caches, compiled Python, local ISOs
├── .shellcheckrc                         shellcheck policy shared by local checks and CI
├── .github/
│   ├── dependabot.yml                    weekly updates for pinned GitHub Actions
│   ├── ISSUE_TEMPLATE/
│   │   └── hardware-report.yml           structured GPU/Wi-Fi/audio/suspend reports; no telemetry
│   └── workflows/
│       └── build-iso.yml                 Stage 2: static checks, privileged trixie build, artifact; Stage 8 hardens release flow
├── LICENSE                               GPL-3.0-or-later for code, scripts, docs, theme CSS, and xfwm4 assets
├── README.md                             Stage 8: what Aaykra is, screenshots, install, Secure Boot, limits
├── CHANGELOG.md                          Stage 8: release notes by version and codename
├── CONTRIBUTING.md                       Stage 8: build/test rules, no third-party APT, licence policy
├── SECURITY.md                           Stage 8: live-session threat model, MOK/Secure Boot, reporting
├── THIRD-PARTY.md                        Stage 8: Debian, Papirus, Inter, Noto, DMZ, Flathub attribution
├── build.sh                              Stage 2: root check, disposable copy, token render, lb build, size gate, output naming
├── test.sh                               Stage 2/8: static validation by default; optional QEMU smoke test with an ISO
├── assets/                               editable original art; CC BY-SA 4.0 unless stated otherwise
├── config/                               live-build configuration and installed root filesystem overlay
├── docs/                                 plan, design system, this tree, build, test, release, maintenance
├── scripts/                              build, render, validation, manifest, release helpers
└── tests/                                QEMU harness and test documentation; no downloaded test images
```

The repository deliberately has no `Makefile`. `build.sh` and `test.sh` are the only entry points that matter; adding a third wrapper would create another place for flags to drift.

### 2.2 `assets/` — original source art

```text
assets/
├── LICENSE                               CC BY-SA 4.0 for the files in this directory
├── README.md                             source-to-installed map, render commands, attribution
├── brand/
│   ├── aaykra-mark.svg                   original "Open A" mark, gradient version, 48×48 viewBox
│   ├── aaykra-mark-mono.svg              currentColor version for GRUB, Plymouth, small sizes
│   ├── aaykra-wordmark.svg               lowercase Inter-derived vector outline for lockups
│   ├── aaykra-lockup.svg                 mark plus wordmark, horizontal lockup
│   └── app-icons/
│       ├── aaykra-start.svg              Start-button mark, 24×24 optical size
│       ├── aaykra-welcome.svg            Welcome app icon
│       ├── aaykra-install.svg            Install Aaykra app icon
│       ├── aaykra-quick-settings.svg     Quick settings app icon
│       ├── aaykra-control-panel.svg      Control Panel app icon
│       └── aaykra-software.svg           Software store launcher icon
├── wallpapers/
│   ├── manifest.json                     name, mode, pair, source, installed path, thumbnail path
│   └── source/
│       ├── morning-current.svg           light; default light wallpaper
│       ├── paper-sky.svg                 light
│       ├── dawn-grid.svg                 light
│       ├── night-current.svg             dark; default dark wallpaper and greeter background
│       ├── graphite-bloom.svg            dark
│       └── deep-orbit.svg                dark
└── boot/
    ├── grub-background.svg               1920×1080, low-contrast centre for readable menu text
    ├── syslinux-splash.svg               800×600 BIOS boot splash; live-build converts to PNG
    ├── plymouth-mark.svg                 monochrome boot mark, rendered at 96 px
    ├── plymouth-spinner.svg              one arc; rotation rendered into 24 frames
    ├── calamares-background.svg          1920×1080 installer background
    └── slideshow/
        ├── 01-fast.svg                   installer slide 1, "Fast"
        ├── 02-familiar.svg               installer slide 2, "Familiar"
        └── 03-yours.svg                  installer slide 3, "Yours"
```

The logo and wallpapers are original vector work. No Microsoft or third-party wallpaper is traced or recoloured. The asset manifest is the only authority for wallpaper pairing; the Welcome app and `aaykra-theme` both read the installed copy.

### 2.3 `config/` — live-build control plane

```text
config/
├── README.md                             live-build layout, “do not build locally”, generated-file rules
├── branding.conf                         single source of truth for name, version, URL, labels, live user, defaults
├── auto/
│   ├── config                            Stage 2: the only lb config invocation; apt-recommends false; trixie; amd64
│   └── clean                             Stage 2: removes disposable build products; never touches tracked files
├── archives/
│   └── README.md                         deliberate no-op: no third-party APT; mirrors are owned by auto/config
├── package-lists/
│   ├── 00-base.list.chroot               Stage 2: minimal Debian base, Python/PyGObject, locale, sudo, certificates
│   ├── 10-desktop.list.chroot            XFCE 4.20, LightDM, slick-greeter, Xorg, panel plugins, accessibility
│   ├── 20-connectivity.list.chroot       NetworkManager, nm-applet, BlueZ, Blueman, Avahi, Wi-Fi tools
│   ├── 30-audio.list.chroot              PipeWire, pipewire-pulse, WirePlumber, Bluetooth SPA, ALSA/UCM, mixer
│   ├── 40-apps.list.chroot               Firefox ESR, Files, Terminal, Mousepad, Celluloid/mpv, viewers, archive, store
│   ├── 50-look.list.chroot               Inter, Noto, JetBrains Mono, Papirus, DMZ, Adwaita/HighContrast, Qt GTK themes
│   ├── 60-firmware.list.chroot           explicit vendor firmware, Intel/AMD microcode, no firmware metapackage sprawl
│   ├── 70-hardware-power-printing.list.chroot
│   │                                     PPD, UPower, brightnessctl, gammastep, CUPS, printer GUI, zram, updates
│   └── 80-installer-live.list.chroot     Calamares, live-boot/config/tools, squashfs/rsync, bootloader and LUKS tools (installer/live packages purged after install)
├── bootloaders/
│   ├── splash.svg                        BIOS splash rendered from assets/boot/syslinux-splash.svg and committed
│   ├── grub-pc/
│   │   └── grub.cfg                      [R] live UEFI GRUB menu and theme loader; shared by grub-pc generation
│   ├── syslinux/
│   │   └── syslinux.cfg                  [R] BIOS boot geometry, timeout, menu colours
│   └── syslinux_common/
│       ├── live.cfg.in                   [R] “Start Aaykra”, “Safe graphics”, and “Install Aaykra” entries
│       ├── menu.cfg                      menu structure; no Debian Installer entry
│       ├── stdmenu.cfg                   title, help line, default selection
│       └── utilities.cfg                 verify-medium and reboot entries
├── hooks/
│   ├── normal/
│   │   ├── 0005-branding.hook.chroot     validates rendered branding, permissions, os-release consistency
│   │   ├── 0010-locale.hook.chroot       generates live locale, keyboard defaults, font cache
│   │   ├── 0015-theme.hook.chroot        builds Aaykra/Aaykra-dark GTK themes from Adwaita + overlay
│   │   ├── 0020-desktop-defaults.hook.chroot
│   │   │                                 seeds skel panel XML from bottom-center layout; fixes ownership/modes
│   │   ├── 0030-services.hook.chroot     enables/masks units; enables zram, fstrim, security updates
│   │   ├── 0040-optimizations.hook.chroot
│   │   │                                 journald cap, NetworkManager connectivity off, apt/flatpak cache hygiene
│   │   ├── 0050-flatpak.hook.chroot      adds system Flathub remote from vendored metadata; no app installs
│   │   ├── 0060-boot-splash.hook.chroot  installs Plymouth theme and rebuilds initramfs deterministically
│   │   ├── 0070-cleanup.hook.chroot      removes apt lists/caches, Papirus variants, temp files; keeps licences
│   │   └── 0080-verify.hook.chroot       fails the build if required files, modes, units, or defaults are absent
│   └── live/
│       └── 0100-verify-binary.hook.binary
│                                         verifies ISO tree, boot menus, GRUB theme, and no installer desktop leak
├── includes.binary/
│   └── boot/
│       └── grub/
│           └── themes/
│               └── aaykra/
│                   ├── theme.txt         live GRUB theme definition
│                   ├── background.png    rendered from assets/boot/grub-background.svg
│                   ├── logo.png          rendered monochrome mark
│                   └── Inter-16.pf2      GRUB bitmap font generated from Debian's Inter package
└── includes.chroot/
    ├── etc/
    └── usr/
```

`includes.binary` is not copied to the installed system. It exists only in the ISO's early boot environment. The installed GRUB theme comes from `/usr/share/grub/themes/aaykra` through the Calamares post-install copy, so an encrypted root does not prevent the bootloader from reading its theme.

### 2.4 `config/includes.chroot/etc` — machine configuration and defaults

```text
etc/
├── X11/
│   ├── Xsession.d/
│   │   └── 90-aaykra-env                 Qt GTK platform theme, X11 backend, no global dark override
│   └── xorg.conf.d/
│       └── 30-aaykra-touchpad.conf       tap-to-click on, two-finger scroll, natural scrolling off
├── apt/
│   └── apt.conf.d/
│       ├── 20auto-upgrades               update lists on; unattended upgrades on
│       └── 52aaykra-unattended-upgrades  Debian-Security origin only; no automatic reboot
├── calamares/
│   ├── settings.conf                     module sequence; no telemetry, no third-party package source
│   ├── branding/
│   │   └── aaykra/
│   │       ├── branding.desc             [R] product name, version, URLs, window behaviour
│   │       ├── show.qml                  [R] branded welcome/slideshow surface
│   │       ├── styles.qss                same tokens as the design system; independent of desktop theme
│   │       ├── logo.png                  installed mark for the step rail
│   │       ├── welcome.png               welcome illustration
│   │       ├── background.png            dark installer field
│   │       └── slide-{01,02,03}.jpg      rendered Fast/Familiar/Yours slides, 1200×675
│   └── modules/
│       ├── welcome.conf                  shows requirements, no web content
│       ├── locale.conf
│       ├── keyboard.conf
│       ├── partition.conf                erases disk only after confirmation; LUKS option; BitLocker warning
│       ├── users.conf                    sudo, audio, video, plugdev, netdev, bluetooth, lpadmin groups
│       ├── summary.conf
│       ├── mount.conf
│       ├── unpackfs.conf                 installs /live/filesystem.squashfs
│       ├── machineid.conf
│       ├── fstab.conf
│       ├── localecfg.conf
│       ├── networkcfg.conf
│       ├── hwclock.conf
│       ├── services-systemd.conf         installed-system unit policy
│       ├── displaymanager.conf           LightDM, no installer-authored autologin
│       ├── grubcfg.conf
│       ├── bootloader.conf               UEFI shim on UEFI; GRUB on BIOS
│       ├── initramfs.conf                rebuilds with splashed initramfs
│       ├── plymouthcfg.conf              selects the Aaykra Plymouth theme
│       ├── removeuser.conf               removes the live account from the target
│       ├── umount.conf
│       ├── finished.conf
│       └── shellprocess-postinstall.conf invokes /usr/local/libexec/aaykra-postinstall in the target
├── default/
│   ├── grub                              installed menu timeout 5, Aaykra theme, quiet splash, os-prober enabled
│   ├── keyboard                          XKBLAYOUT=us default; Calamares writes the chosen layout
│   ├── locale                            LANG=en_US.UTF-8 live default; Calamares writes the chosen locale
│   └── zramswap                          zstd, 50% RAM, priority 100
├── firefox-esr/
│   ├── firefox-esr.js                    telemetry, studies, Pocket, sponsored tiles, nag, blank start page
│   └── policies/
│       └── policies.json                 disables default-browser prompt and background experiments
├── fonts/
│   └── conf.d/
│       └── 60-aaykra.conf                Inter → Noto Sans → Noto CJK → sans-serif; mono fallback; hinting
├── initramfs-tools/
│   └── conf.d/
│       └── aaykra-splash.conf            framebuffer and Plymouth enabled; zstd initramfs
├── issue                                 [R] tty issue with product and live-session note
├── issue.net                             [R] matching network issue text
├── lightdm/
│   ├── lightdm.conf.d/
│   │   ├── 50-aaykra.conf                greeter-session=slick-greeter; user-session=xfce; guest disabled
│   │   └── 60-aaykra-live.conf           [R][L] live autologin only; removed by post-install
│   └── slick-greeter.conf                fixed dark greeter, Night Current background, Aaykra lockup, font
├── locale.gen                            en_US.UTF-8 only on live; installer generates the chosen locale
├── lsb-release                           [R] Debian-compatible distributor metadata
├── NetworkManager/
│   └── conf.d/
│       └── 99-aaykra.conf                connectivity URI disabled; manual captive-portal handling documented
├── plymouth/
│   └── plymouthd.conf                    Theme=aaykra; short show delay
├── profile.d/
│   └── aaykra.sh                         terminal-session environment matching /etc/X11/Xsession.d
├── skel/
│   └── .config/
│       ├── Thunar/
│       │   └── uca.xml                   “Open Terminal Here”, safe bulk rename, no destructive custom actions
│       └── xfce4/
│           ├── helpers.rc                Firefox, Files, Terminal, image/PDF/media associations
│           ├── terminal/
│           │   └── terminalrc            light default palette, Inter/JetBrains Mono, 10 pt
│           └── xfconf/
│               └── xfce-perchannel-xml/
│                   ├── aaykra.xml        mode, accent, panel position/alignment, compositor, wallpaper pairing
│                   ├── thunar.xml        details view, folders first, tabs, image preview pane remembered
│                   ├── xfce4-desktop.xml desktop icons, single-click off, default wallpaper path
│                   ├── xfce4-keyboard-shortcuts.xml
│                   │                     Super (Start), Super+arrows/Shift+arrows (tile), Super+D/E/L/I/A/Shift+S, Print (screenshot), Ctrl+Shift+Esc and Super+Shift+Esc (task manager), Super+Tab fallback
│                   ├── xfce4-notifyd.xml notifications top-right, 8 s, no sound except critical battery
│                   ├── xfce4-panel.xml   [G] copied from bottom-center.xml by hook 0020
│                   ├── xfce4-power-manager.xml
│                   │                     lock on suspend, 10-minute blank, no automatic suspend on AC
│                   ├── xfce4-session.xml no session restore, logout confirmation on
│                   ├── xfwm4.xml         Aaykra-dark/light theme, snap/tile, double-click maximise, xfwm4 compositor off
│                   └── xsettings.xml     Inter 10, Papirus, DMZ-White 24, RGB antialias, no forced DPI
├── sudoers.d/
│   └── 90-aaykra-live                    [L] scoped NOPASSWD only for /usr/bin/calamares; mode 0440
├── sysctl.d/
│   └── 99-aaykra.conf                    swappiness 180, page-cluster 0, vfs_cache_pressure 50
├── systemd/
│   ├── journald.conf.d/
│   │   └── 50-aaykra.conf                SystemMaxUse=200M; RuntimeMaxUse=32M
│   └── logind.conf.d/
│       └── 50-aaykra.conf                lid suspend, power-key poweroff, no idle inhibitor override
├── xdg/
│   ├── autostart/
│   │   ├── aaykra-live-session.desktop   [L] copies the install launcher to the live Desktop; opens it on install-boot
│   │   ├── aaykra-session-init.desktop   starts compositor/Alt-Tab, applies paired wallpaper, seeds pointers
│   │   ├── aaykra-welcome.desktop        first-run Welcome; no-op after marker
│   │   ├── blueman.desktop               [O] conditional wrapper; exits when no Bluetooth adapter
│   │   └── org.gnome.Software.desktop    [O] Hidden=true; store starts only when opened
│   ├── mimeapps.list                     Firefox, Files, Terminal, Celluloid, Atril, Ristretto, File Roller
│   └── user-dirs.defaults                English Desktop/Documents/Downloads/Music/Pictures/Videos
```

Three details are intentional:

- `calamares` branding lives under `/etc/calamares/branding/aaykra`, matching Debian's packaged search path and keeping installer theme data out of `/usr` package space.
- `xfce4-panel.xml` is generated from one of the four panel layouts rather than duplicated in skel. The four layouts remain the only editable panel sources.
- zram is configured only through `/etc/default/zramswap`; no zram-generator unit or file is installed.

### 2.5 `config/includes.chroot/usr` — installed programs, themes, and data

```text
usr/
├── lib/
│   └── os-release                      [R] branded vendor release; /etc/os-release stays the base-files symlink
├── local/
│   ├── bin/
│   │   ├── aaykra-benchmark             RAM, process, and boot-time report for the release checklist
│   │   ├── aaykra-bluetooth-applet      starts Blueman only when an adapter exists
│   │   ├── aaykra-compositor            switches picom+alttab and xfwm4-native presets at runtime
│   │   ├── aaykra-install               [L] Calamares launcher; removed from the installed system
│   │   ├── aaykra-live-session          [L] desktop shortcut, install-boot flag, first-run live state
│   │   ├── aaykra-panel-layout          applies bottom/top × left/center layout and restarts the panel
│   │   ├── aaykra-quick-settings        anchored GTK3 quick-settings popup
│   │   ├── aaykra-session-init          one-shot login initialisation; exits to keep idle RAM low
│   │   ├── aaykra-theme                 mode, accent, wallpaper-pair, terminal, GTK/Qt consistency
│   │   └── aaykra-welcome               Welcome/first-run GUI, driver and Flatpak pages
│   ├── lib/
│   │   └── aaykra/
│   │       ├── __init__.py              package marker and version lookup
│   │       ├── branding.py              reads /usr/share/aaykra/branding.json; no hard-coded product strings
│   │       ├── catalog.py               common JSON loading, app/cheat-sheet/driver models
│   │       ├── common.py                XDG paths, logging, subprocess error handling, live detection
│   │       ├── compositor.py            picom process, xfwm4 fallback, alttab lifecycle
│   │       ├── drivers.py               hardware summary and install-plan generation; no shell interpolation
│   │       ├── flatpak.py               Flathub state, install/remove calls, progress parsing
│   │       ├── live.py                  /run/live detection, install-boot flag, cleanup policy
│   │       ├── panel.py                 layout copy, xfconf write, xfce4-panel restart
│   │       ├── quick_settings.py        Wi-Fi, Bluetooth, volume, brightness, night light, battery, mode
│   │       ├── theme.py                 token validation, GTK/Qt/terminal application, Firefox mode check
│   │       └── welcome.py               pages, first-run marker, inline error states
│   ├── libexec/
│   │   ├── aaykra-driver-helper         root-only pkexec helper; package allowlist and apt progress output
│   │   └── aaykra-postinstall           runs inside target; removes [L] files, live APT sources, installer/live packages; installs Debian sources
│   └── share/
│       └── applications/
│           ├── aaykra-control-panel.desktop  “Control Panel”, opens xfce4-settings-manager
│           ├── aaykra-install.desktop        [L] “Install Aaykra”; removed from the installed system
│           ├── aaykra-quick-settings.desktop panel launcher for the popup
│           ├── aaykra-welcome.desktop        first-run and manual Welcome launcher
│           ├── org.gnome.Software.desktop    [O] Name=Software, Aaykra store icon; package ID retained
│           ├── thunar.desktop                [O] Name=Files, folder icon; Exec remains Thunar
│           └── xfce-settings-manager.desktop [O] NoDisplay=true; replaced by Control Panel
└── share/
    ├── aaykra/
    │   ├── branding.json                 [R] runtime machine-readable branding
    │   ├── defaults.json                 light mode, blue accent, bottom centre panel, picom, paired wallpaper
    │   ├── wallpapers.json               generated from assets/wallpapers/manifest.json; never hand-edited
    │   ├── apps.json                     curated opt-in Flathub catalogue; no preinstalled apps
    │   ├── drivers.json                  Debian package allowlist for NVIDIA and missing firmware
    │   ├── cheatsheet.json               Windows-to-Aaykra mapping used by Welcome and docs
    │   ├── panel-layouts/
    │   │   ├── bottom-center.xml         default; expandable spacers, optical centre
    │   │   ├── bottom-left.xml           Windows 10-familiar left group
    │   │   ├── top-center.xml            top placement, same group order
    │   │   └── top-left.xml              top-left placement
    │   ├── theme/
    │   │   ├── tokens.json               canonical machine-readable light/dark/accent tokens
    │   │   ├── gtk-3.0/aaykra.css        thin Adwaita named-colour and component overlay
    │   │   ├── gtk-4.0/aaykra.css        libadwaita accent and rounded-control overlay
    │   │   ├── terminal-light.rc         palette fragment merged into terminalrc
    │   │   └── terminal-dark.rc          palette fragment merged into terminalrc
    │   ├── compositor/
    │   │   └── picom.conf                GLX, 12 px corners, shadows, 160 ms fade, blur off, fullscreen unredirect
    │   ├── flatpak/
    │   │   └── flathub.flatpakrepo       vendored published metadata; GPG key retained; hash checked in hook
    │   ├── apt/
    │   │   └── debian.sources            stable trixie deb822 sources copied into the installed target
    │   └── brand/
    │       ├── aaykra-mark.svg           installed vector mark
    │       ├── aaykra-mark-mono.svg      monochrome vector mark
    │       ├── aaykra-lockup.svg         greeter/About lockup
    │       ├── aaykra-mark-96.png        Plymouth / installer mark
    │       ├── aaykra-mark-256.png       About / app surfaces
    │       └── aaykra-lockup-480x96.png  greeter and Welcome header
    ├── backgrounds/
    │   └── aaykra/
    │       ├── morning-current.jpg       3840×2160, quality 92
    │       ├── paper-sky.jpg
    │       ├── dawn-grid.jpg
    │       ├── night-current.jpg
    │       ├── graphite-bloom.jpg
    │       ├── deep-orbit.jpg
    │       └── thumbnails/
    │           ├── morning-current.jpg   480×270
    │           ├── paper-sky.jpg
    │           ├── dawn-grid.jpg
    │           ├── night-current.jpg
    │           ├── graphite-bloom.jpg
    │           └── deep-orbit.jpg
    ├── doc/
    │   └── aaykra/
    │       ├── copyright                 code GPL, artwork CC BY-SA, third-party attribution map
    │       └── README                    live password/install note, Secure Boot, privacy, no telemetry
    ├── grub/
    │   └── themes/
    │       └── aaykra/
    │           ├── theme.txt             installed GRUB theme; copied to /boot/grub/themes by post-install
    │           ├── background.png
    │           ├── logo.png
    │           └── Inter-16.pf2
    ├── icons/
    │   └── hicolor/
    │       ├── scalable/
    │       │   └── apps/
    │       │       ├── aaykra-start.svg
    │       │       ├── aaykra-welcome.svg
    │       │       ├── aaykra-install.svg
    │       │       ├── aaykra-quick-settings.svg
    │       │       ├── aaykra-control-panel.svg
    │       │       └── aaykra-software.svg
    │       └── {24x24,32x32,48x48,64x64,128x128,256x256}/
    │           └── apps/
    │               ├── aaykra-start.png
    │               ├── aaykra-welcome.png
    │               ├── aaykra-install.png
    │               ├── aaykra-quick-settings.png
    │               ├── aaykra-control-panel.png
    │               └── aaykra-software.png
    ├── plymouth/
    │   └── themes/
    │       └── aaykra/
    │           ├── aaykra.plymouth      metadata, script plugin, 24 fps
    │           ├── aaykra.script        logo fade and rotating accent arc
    │           ├── logo.png             96×96 monochrome mark
    │           └── spinner-{00..23}.png 24 frames, 64×64
    ├── polkit-1/
    │   └── actions/
    │       └── org.aaykra.drivers.policy
    │                                     auth_admin for the scoped driver helper only
    └── themes/
        ├── Aaykra/
        │   ├── index.theme              [G] generated metadata for the light overlay
        │   ├── gtk-3.0/
        │   │   └── gtk.css              [G] Adwaita scaffold + aaykra.css overlay
        │   ├── gtk-4.0/
        │   │   └── gtk.css              [G] libadwaita accent overlay
        │   └── xfwm4/
        │       ├── themerc              light titlebar, border, font, button layout
        │       ├── {close,hide,maximize,menu,shade,stick}-{active,inactive,prelight,pressed}.xpm
        │       ├── {shade,stick}-toggled-{active,inactive,prelight,pressed}.xpm
        │       ├── {bottom,bottom-left,bottom-right,left,right,top-left,top-right}-{active,inactive}.xpm
        │       └── title-{1,2,3,4,5}-{active,inactive}.xpm
        └── Aaykra-dark/
            ├── index.theme              [G]
            ├── gtk-3.0/gtk.css          [G]
            ├── gtk-4.0/gtk.css          [G]
            └── xfwm4/
                ├── themerc              dark titlebar; same button geometry
                ├── {close,hide,maximize,menu,shade,stick}-{active,inactive,prelight,pressed}.xpm
                ├── {shade,stick}-toggled-{active,inactive,prelight,pressed}.xpm
                ├── {bottom,bottom-left,bottom-right,left,right,top-left,top-right}-{active,inactive}.xpm
                └── title-{1,2,3,4,5}-{active,inactive}.xpm
```

The GTK theme is not a fork. Hook `0015` copies the installed Adwaita scaffold and appends the small Aaykra overlay; if Adwaita is exposed only as a GTK resource, the hook imports the resource instead. The xfwm4 assets are original GPL artwork authored for Aaykra.

### 2.6 `scripts/` — build, render, and verify

```text
scripts/
├── ci-build.sh                           privileged-container entrypoint; installs deps, runs build, returns artifact paths
├── collect-manifest.sh                   dpkg-query manifest, build-info.json, SHA-256/SHA-512, size gate report
├── install-build-deps.sh                 pins the build-tool set inside debian:trixie; no runtime packages
├── make-release-parts.sh                 splits an ISO over 2 GiB into <2 GiB parts and emits a reassembly script
├── reassemble-iso.sh                     checked-in reassembly helper; also copied into split releases
├── render-assets.sh                      SVG to PNG/JPEG/XPM plus wallpaper JSON into config; deterministic; used by maintainers
├── render-branding.py                    validates branding.conf and expands @AAYKRA_*@ in the build copy
├── validate.sh                           shell/Python/XML/JSON/YAML/QML/desktop/licence/tree checks
├── verify-packages.sh                    apt-cache checks every package list entry against trixie
└── verify-reproducibility.sh             compares two manifests/checksums; reports expected apt drift
```

`render-assets.sh` is not part of `lb build`. Rendered derivatives are committed and reviewed. The ISO build therefore does not need ImageMagick, Inkscape, or an SVG rasteriser, and asset rendering cannot make two ISO builds differ because of a host font or renderer version.

### 2.7 `tests/` — ISO and hardware verification

```text
tests/
├── README.md                             what can be proven statically vs in QEMU vs only on real hardware
└── qemu/
    ├── lib.sh                            OVMF discovery, disk images, networking, timeout cleanup
    ├── run-live.sh                       boot live ISO in BIOS and UEFI; collect serial and screenshot
    └── run-install.sh                    guided Calamares install run; leaves a qcow2 for first-boot inspection
```

QEMU cannot validate picom on real GPUs, Wi-Fi firmware, Bluetooth audio, suspend/resume, printer discovery, or Secure Boot MOK enrolment. Those stay on the real-hardware checklist in `docs/05-testing.md` and are not claimed by CI.

### 2.8 `docs/` and generated outputs

```text
docs/
├── README.md                             index and document ownership
├── 01-plan.md                            product plan, targets, feature matrix, gaps, licensing, hardware flags
├── 02-design-system.md                   visual source of truth and component specifications
├── 03-tree.md                            this inventory
├── 04-build.md                           GitHub setup, container build, snapshots, artifacts, release splitting
├── 05-testing.md                         static, QEMU, and real-hardware matrices; target measurements
├── 06-release.md                         versioning, tags, checksums, signing, 2 GiB release-asset handling
├── 07-maintenance.md                     package refresh, branding rename, theme/asset changes, licence audit
└── 08-known-issues.md                    Snap flyout, preview pane, Alt+Tab compositor, calendar, Secure Boot, HiDPI
```

```text
build/                                    [B] disposable; ignored
└── live/                                 [B] copy of config/ with rendered tokens, plus live-build state
    ├── config/                           [G] rendered control plane; source tree untouched
    ├── cache/
    ├── bootstrap/
    ├── chroot/
    ├── binary/
    └── live-image-amd64.hybrid.iso       [B] untagged intermediate; build.sh renames on success

out/                                      [B] ignored; the only directory CI uploads
├── aaykra-1.0-amd64.iso                  [B] release ISO when under 2,500,000,000 bytes
├── aaykra-1.0-amd64.iso.part.aa          [B] only when the ISO exceeds GitHub's 2 GiB per-asset limit
├── aaykra-1.0-amd64.iso.part.ab          [B] second part; two parts cover the 2.5 GB ceiling
├── aaykra-1.0-amd64.iso.reassemble.sh    [B] generated, self-contained split-release helper
├── SHA256SUMS                            [B] ISO or parts plus manifest
├── SHA512SUMS                            [B] ISO or parts plus manifest
├── manifest.txt                          [B] package:version, sorted, from the built chroot
└── build-info.json                       [B] commit, source date, live-build version, sizes, checksums, brand
```

No file under `build/` or `out/` is committed. The GitHub Actions artifact keeps the single ISO even when a tagged release must split it. The 2 GiB limit is a GitHub release-asset rule, not an Aaykra ISO constraint.

---

## 3. Path invariants

| Concern | Single source of truth | Enforced by |
|---|---|---|
| Product name, version, URLs, ISO labels, live user | `config/branding.conf` | `scripts/render-branding.py`, `config/auto/config`, hook 0005 |
| Build options | `config/auto/config` | `build.sh` refuses extra `lb config` flags |
| Package selection | `config/package-lists/*.list.chroot` | `scripts/verify-packages.sh`, hook 0080 |
| Panel layouts | `usr/share/aaykra/panel-layouts/*.xml` | `aaykra-panel-layout`, hook 0020 |
| Visual tokens | `usr/share/aaykra/theme/tokens.json` | `aaykra-theme`, GTK overlay generation |
| Wallpaper modes and pairs | `assets/wallpapers/manifest.json` | `render-assets.sh` emits installed `wallpapers.json`; `validate.sh` checks sync |
| Live-only cleanup | `usr/local/libexec/aaykra-postinstall` | Calamares shellprocess; hook 0080 verifies list |
| Debian APT sources in installed system | `usr/share/aaykra/apt/debian.sources` | `aaykra-postinstall` |
| Flathub metadata | `usr/share/aaykra/flatpak/flathub.flatpakrepo` | hook 0050 hash check |
| Original art | `assets/` plus tracked derivatives | `scripts/render-assets.sh`, licence check |

Additional invariants:

- Every executable under `usr/local/bin`, `usr/local/libexec`, `config/auto`, `config/hooks`, and `scripts/` carries mode 0755 or is made 0755 by the build. `sudoers.d/90-aaykra-live` is installed mode 0440.
- No symlinks cross out of the chroot. Wallpaper and icon references are `file:///usr/share/...` or icon names, not relative symlinks into `assets/`.
- No background web content, telemetry, or third-party code fetch. Debian security updates are automatic; Flathub app and Debian driver installs are explicit user actions. The ISO itself is offline-complete.
- `packagekit` remains D-Bus activated; GNOME Software is not autostarted.
- `/etc/skel` is the only desktop-default source. No user files are baked into `/home`. `aaykra.xml` and `defaults.json` must carry identical mode, accent, panel, compositor, and wallpaper defaults; `validate.sh` fails on drift.
- The only Debian application-menu entries overridden under `/usr/local/share/applications` are `thunar.desktop`, `org.gnome.Software.desktop`, and `xfce-settings-manager.desktop`. Each keeps the package's `Exec` and changes only user-facing name/icon/visibility. The only autostart entries overridden under `/etc/xdg/autostart` are `blueman.desktop` and `org.gnome.Software.desktop`.
- `aaykra-postinstall` removes the live autologin, `sudoers.d/90-aaykra-live`, `aaykra-install`, its menu entry and Desktop copy, the live-session autostart/helper, live-only APT sources, and the live/installer package set. The installed system starts at the greeter with the user's chosen account and only stable Debian sources.

---

## 4. Stage ownership

| Stage | Primary paths added |
|---|---|
| 1 | `docs/01-plan.md`, `docs/02-design-system.md`, `docs/03-tree.md` |
| 2 | `config/branding.conf`, `config/auto/*`, `config/archives/*`, all package lists, `config/README.md`, `build.sh`, `test.sh`, `.github/workflows/build-iso.yml`, root licence and ignore/editor/CI metadata, build/render/manifest/release scripts, validation and package-verification scripts |
| 3 | `assets/brand`, `assets/wallpapers`, `assets/boot`, app icons, Aaykra/Aaykra-dark themes, panel layouts, skel xfconf, terminal/Firefox defaults, compositor and theme CLIs |
| 4 | Welcome, quick settings, drivers helper, Flatpak catalogue, polkit action, desktop entries, live-session script, cheat sheet |
| 5 | Calamares settings and branding, module configs, `aaykra-postinstall` with live/installer package purge, installed APT sources |
| 6 | GRUB, syslinux, Plymouth, LightDM/slick-greeter, lock screen defaults, live autologin |
| 7 | Service masking, sysctl/zram/fstrim, Flatpak remote hook, unattended upgrades, cleanup and verification hooks |
| 8 | README and policy docs, QEMU harness, CI hardening, licence audit, first CI build, release checks |

Stages 3 and 4 both touch `usr/share/aaykra`; Stage 4 owns the JSON catalogues and application code, while Stage 3 owns visual tokens and desktop defaults. No stage edits another stage's source of truth without updating this document.

---

## 5. Deliberate omissions

These are not accidentally missing files:

- No `config/archives/*.list.chroot`: the main Debian sources are generated by `lb config`; adding a duplicate list would create two competing URLs and break the optional snapshot pin. Any future third-party repository requires a design review and a licence review, not a file drop.
- No full GTK theme directory in git: the theme is generated from Debian's Adwaita plus the thin overlay. This keeps security and accessibility fixes from the distribution.
- No `papirus-folders`: it is not a Debian package. Papirus folder colours remain upstream blue.
- No preinstalled Flatpak apps: only the Flathub remote and a curated catalogue are installed. This preserves the ISO and RAM budgets.
- No TLP: power-profiles-daemon is the single power policy owner.
- No Bibata cursor: its installed size is incompatible with the ISO target; DMZ-White is used.
- No Microsoft fonts, icons, wallpapers, sounds, logos, or theme names.
- No Debian Installer: Calamares is the only installer. Boot entries launch the live desktop or start the installer inside it.
- No custom Calamares APT repository: every installer package comes from Debian trixie or the live squashfs.
- No screenshots in the initial tree. `docs/` screenshots are added only after a successful CI build and are labelled as CI or hardware captures.
