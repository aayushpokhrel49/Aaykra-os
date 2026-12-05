# Third-Party Attribution

This document lists all third-party components used in Aaykra, their licenses, and attribution requirements.

## Debian Packages

All packages installed from Debian 13 (trixie) repositories. Each package retains its original license. Key packages:

| Package | License | Homepage |
|---------|---------|----------|
| base-files | GPL-3.0+ | https://packages.debian.org/base-files |
| bash | GPL-3.0+ | https://www.gnu.org/software/bash/ |
| systemd | LGPL-2.1+ | https://systemd.io/ |
| linux-image-amd64 | GPL-2.0 | https://kernel.org/ |
| xfce4-* | GPL-2.0+ / LGPL-2.1+ | https://xfce.org/ |
| lightdm | GPL-3.0+ | https://github.com/canonical/lightdm |
| slick-greeter | GPL-3.0+ | https://github.com/linuxmint/slick-greeter |
| calamares | GPL-3.0+ | https://calamares.io/ |
| firefox-esr | MPL-2.0 | https://www.mozilla.org/firefox/ |
| thunar | GPL-2.0+ / LGPL-2.1+ | https://docs.xfce.org/xfce/thunar/start |
| pipewire | MIT | https://pipewire.org/ |
| wireplumber | MIT | https://pipewire.org/ |
| flatpak | LGPL-2.1+ | https://flatpak.org/ |
| gnome-software | GPL-2.0+ | https://gitlab.gnome.org/GNOME/gnome-software |
| papirus-icon-theme | GPL-3.0+ | https://github.com/PapirusDevelopmentTeam/papirus-icon-theme |
| adwaita-icon-theme | LGPL-3.0+ | https://gitlab.gnome.org/GNOME/adwaita-icon-theme |
| gnome-themes-extra | GPL-2.0+ | https://gitlab.gnome.org/GNOME/gnome-themes-extra |
| dmz-cursor-theme | MIT | https://github.com/linuxmint/dmz-cursor-theme |
| fonts-inter | OFL-1.1 | https://github.com/rsms/inter |
| fonts-jetbrains-mono | OFL-1.1 | https://github.com/JetBrains/JetBrainsMono |
| fonts-noto-* | OFL-1.1 / Apache-2.0 | https://github.com/googlefonts/noto-fonts |
| alttab | GPL-3.0+ | https://github.com/sagb/alttab |
| picom | MIT | https://github.com/yshui/picom |
| zram-tools | GPL-3.0+ | https://github.com/vaeth/zram-tools |
| plymouth | GPL-2.0+ | https://www.freedesktop.org/wiki/Software/Plymouth/ |
| grub2 | GPL-3.0+ | https://www.gnu.org/software/grub/ |
| shim | BSD-3-Clause | https://github.com/rhboot/shim |

**Full package list**: See `config/package-lists/*.list.chroot` (207 packages total).

All Debian packages are governed by their respective licenses as documented in `/usr/share/doc/<package>/copyright` on the installed system.

## Original Artwork (CC BY-SA 4.0)

The following original artwork is created for Aaykra and licensed under Creative Commons Attribution-ShareAlike 4.0 International (CC BY-SA 4.0):

### Brand Assets (`assets/brand/`)

| File | Description |
|------|-------------|
| `aaykra-mark.svg` | Gradient "Open A" mark (48×48) |
| `aaykra-mark-mono.svg` | Monochrome currentColor version |
| `aaykra-wordmark.svg` | Lowercase "aaykra" in Inter |
| `aaykra-lockup.svg` | Horizontal mark + wordmark |

### App Icons (`assets/brand/app-icons/`)

| File | Description |
|------|-------------|
| `aaykra-start.svg` | Start button mark (24×24) |
| `aaykra-welcome.svg` | Welcome app icon |
| `aaykra-install.svg` | Install Aaykra app icon |
| `aaykra-quick-settings.svg` | Quick settings app icon |
| `aaykra-control-panel.svg` | Control Panel app icon |
| `aaykra-software.svg` | Software store launcher icon |

### Wallpapers (`assets/wallpapers/`)

| File | Mode | Pair |
|------|------|------|
| `morning-current.svg` | Light | night-current |
| `paper-sky.svg` | Light | graphite-bloom |
| `dawn-grid.svg` | Light | deep-orbit |
| `night-current.svg` | Dark | morning-current |
| `graphite-bloom.svg` | Dark | paper-sky |
| `deep-orbit.svg` | Dark | dawn-grid |

### Boot Assets (`assets/boot/`)

| File | Description |
|------|-------------|
| `plymouth-spinner.svg` | 64×64 spinner base |
| `calamares-background.svg` | 1920×1080 installer background |
| `grub-background.svg` | 1920×1080 GRUB background |
| `syslinux-splash.svg` | 800×600 BIOS splash |
| `slideshow/slide-01.svg` | "Welcome to Aaykra" |
| `slideshow/slide-02.svg` | "Familiar Desktop" |
| `slideshow/slide-03.svg` | "Essential Apps" |

**Attribution required**: "Artwork by Aaykra Project, licensed under CC BY-SA 4.0"

## Fonts

| Font | License | Source |
|------|---------|--------|
| Inter | OFL-1.1 | https://github.com/rsms/inter |
| JetBrains Mono | OFL-1.1 | https://github.com/JetBrains/JetBrainsMono |
| Noto Sans | OFL-1.1 | https://github.com/googlefonts/noto-fonts |
| Noto Sans CJK | OFL-1.1 | https://github.com/googlefonts/noto-cjk |
| Noto Serif | OFL-1.1 | https://github.com/googlefonts/noto-fonts |
| Noto Mono | OFL-1.1 | https://github.com/googlefonts/noto-fonts |
| Noto Color Emoji | OFL-1.1 | https://github.com/googlefonts/noto-emoji |

All fonts from Debian packages (`fonts-inter`, `fonts-jetbrains-mono`, `fonts-noto-*`).

## Icons

| Icon Set | License | Source |
|----------|---------|--------|
| Papirus | GPL-3.0+ | https://github.com/PapirusDevelopmentTeam/papirus-icon-theme |
| Adwaita | LGPL-3.0+ | https://gitlab.gnome.org/GNOME/adwaita-icon-theme |
| DMZ-White (cursors) | MIT | https://github.com/linuxmint/dmz-cursor-theme |
| hicolor | GPL-2.0+ | Freedesktop.org |
| HighContrast (fallback) | LGPL-3.0+ | gnome-themes-extra |

## Themes

| Theme | License | Source |
|-------|---------|--------|
| Adwaita (base) | LGPL-3.0+ | GTK |
| Aaykra (overlay) | CC BY-SA 4.0 | Original |
| Aaykra-dark (overlay) | CC BY-SA 4.0 | Original |
| xfwm4 assets | CC BY-SA 4.0 | Original |

The Aaykra GTK themes are thin overlays on Adwaita/Adwaita-dark, not forks.

## Flatpak/Flathub

Flathub remote configured system-wide. Apps installed from Flathub retain their individual licenses.

Curated catalogue in `usr/share/aaykra/apps.json` includes (examples):

| App ID | License | Homepage |
|--------|---------|----------|
| com.valvesoftware.Steam | Proprietary | https://store.steampowered.com/ |
| com.discordapp.Discord | Proprietary | https://discord.com/ |
| org.telegram.desktop | GPL-3.0+ | https://desktop.telegram.org/ |
| com.spotify.Client | Proprietary | https://spotify.com/ |
| org.libreoffice.LibreOffice | MPL-2.0 | https://www.libreoffice.org/ |
| org.gimp.GIMP | GPL-3.0+ | https://www.gimp.org/ |
| org.inkscape.Inkscape | GPL-2.0+ | https://inkscape.org/ |
| com.obsproject.Studio | GPL-2.0+ | https://obsproject.com/ |
| com.visualstudio.code | MIT (parts proprietary) | https://code.visualstudio.com/ |

**No preinstalled Flatpak apps** — only the Flathub remote and curated catalogue.

## Build Tools

| Tool | License | Homepage |
|------|---------|----------|
| live-build | GPL-3.0+ | https://salsa.debian.org/live-team/live-build |
| debootstrap | MIT | https://salsa.debian.org/installer-team/debootstrap |
| xorriso | GPL-3.0+ | https://www.gnu.org/software/xorriso/ |
| squashfs-tools | GPL-2.0+ | https://github.com/plougher/squashfs-tools |
| syslinux | GPL-2.0+ | https://www.syslinux.org/ |
| ImageMagick | ImageMagick | https://imagemagick.org/ |
| rsvg-convert (librsvg) | LGPL-2.1+ | https://wiki.gnome.org/Projects/LibRsvg |
| shellcheck | GPL-3.0+ | https://github.com/koalaman/shellcheck |

## Attribution Summary

### For Redistribution

If you redistribute Aaykra (ISO or installed system), you must:

1. **Preserve licence files**: Include `LICENSE` (GPL-3.0), `assets/LICENSE` (CC BY-SA 4.0)
2. **Preserve Debian package licences**: `/usr/share/doc/*/copyright` on installed system
3. **Attribute artwork**: "Artwork by Aaykra Project, licensed under CC BY-SA 4.0"
4. **Attribute fonts**: Per OFL-1.1 requirements (font files unmodified)
5. **No Microsoft assets**: Confirm no Microsoft logos, sounds, wallpapers, or theme names

### For Derivative Works

If you create a derivative distribution based on Aaykra:

1. Change product name, branding, and codename
2. Update `config/branding.conf` and all branding tokens
3. Regenerate artwork or replace with your own
4. Update documentation references
5. Comply with all upstream licences (GPL-3.0, CC BY-SA 4.0, OFL-1.1, etc.)

## Licence Texts

### GPL-3.0-or-later

See root `LICENSE` file.

### CC BY-SA 4.0

See `assets/LICENSE` file.

Full text: https://creativecommons.org/licenses/by-sa/4.0/legalcode

### OFL-1.1 (Fonts)

Full text: https://scripts.sil.org/cms/scripts/page.php?site_id=nrsi&id=OFL

### MIT (DMZ cursors, picom, etc.)

Full text: https://opensource.org/licenses/MIT

### LGPL-2.1+ (GTK, systemd, Flatpak, etc.)

Full text: https://www.gnu.org/licenses/lgpl-2.1.html

## Compliance

This project makes a good-faith effort to comply with all upstream licences. If you believe any attribution is missing or incorrect, please file an issue.