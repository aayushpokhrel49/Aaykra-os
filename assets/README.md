# Assets Documentation

This directory contains all original source artwork for Aaykra. Rendered derivatives are committed to `config/includes.chroot/` by `scripts/render-assets.sh`.

## Licence

All files in this directory are licensed under **Creative Commons Attribution-ShareAlike 4.0 International (CC BY-SA 4.0)**.

See `LICENSE` file for full text.

**Attribution**: "Artwork by Aaykra Project, licensed under CC BY-SA 4.0"

## Directory Structure

```
assets/
├── LICENSE                 # CC BY-SA 4.0 licence text
├── README.md               # This file
├── brand/
│   ├── aaykra-mark.svg           # Gradient "Open A" mark, 48×48
│   ├── aaykra-mark-mono.svg      # Monochrome currentColor version
│   ├── aaykra-wordmark.svg       # Lowercase "aaykra" in Inter
│   ├── aaykra-lockup.svg         # Horizontal mark + wordmark
│   └── app-icons/
│       ├── aaykra-start.svg          # Start button (24×24)
│       ├── aaykra-welcome.svg        # Welcome app
│       ├── aaykra-install.svg        # Install Aaykra
│       ├── aaykra-quick-settings.svg # Quick Settings
│       ├── aaykra-control-panel.svg  # Control Panel
│       └── aaykra-software.svg       # Software store
├── wallpapers/
│   ├── manifest.json               # Single source of truth for wallpaper pairing
│   ├── morning-current.svg         # Light, pairs with night-current
│   ├── paper-sky.svg               # Light, pairs with graphite-bloom
│   ├── dawn-grid.svg               # Light, pairs with deep-orbit
│   ├── night-current.svg           # Dark, pairs with morning-current
│   ├── graphite-bloom.svg          # Dark, pairs with paper-sky
│   └── deep-orbit.svg              # Dark, pairs with dawn-grid
└── boot/
    ├── plymouth-spinner.svg    # 64×64 spinner base (24 frames rendered)
    ├── calamares-background.svg   # 1920×1080 installer background
    ├── grub-background.svg        # 1920×1080 GRUB background
    ├── syslinux-splash.svg        # 800×600 BIOS splash
    └── slideshow/
        ├── 01-fast.svg          # "Welcome to Aaykra"
        ├── 02-familiar.svg      # "Familiar Desktop"
        └── 03-yours.svg         # "Essential Apps"
```

## Source-to-Installed Map

| Source | Rendered To | Installed Location | Tool |
|--------|-------------|-------------------|------|
| `brand/*.svg` | PNG (24, 32, 48, 64, 128, 256) | `/usr/share/icons/hicolor/*/apps/` | `render-assets.sh` |
| `brand/aaykra-mark.svg` | PNG 96, 256 | `/usr/share/aaykra/brand/` | `render-assets.sh` |
| `brand/aaykra-lockup.svg` | PNG 480×96 | `/usr/share/aaykra/brand/` | `render-assets.sh` |
| `wallpapers/*.svg` | JPEG 3840×2160 (q92) | `/usr/share/backgrounds/aaykra/` | `render-assets.sh` |
| `wallpapers/*.svg` | JPEG 480×270 (q85) | `/usr/share/backgrounds/aaykra/thumbnails/` | `render-assets.sh` |
| `boot/plymouth-spinner.svg` | PNG 64×64 × 24 frames | `/usr/share/plymouth/themes/aaykra/` | `render-assets.sh` |
| `boot/calamares-background.svg` | PNG 1920×1080 | `/etc/calamares/branding/aaykra/` | `render-assets.sh` |
| `boot/grub-background.svg` | PNG 1920×1080 | `/usr/share/grub/themes/aaykra/` + binary | `render-assets.sh` |
| `boot/syslinux-splash.svg` | PNG 640×480 | `/config/bootloaders/splash.svg` | `render-assets.sh` |
| `boot/slideshow/*.svg` | JPEG 1200×675 (q92) | `/etc/calamares/branding/aaykra/` | `render-assets.sh` |
| `brand/aaykra-mark-mono.svg` | PNG 96×96 | `/usr/share/plymouth/themes/aaykra/logo.png` | `render-assets.sh` |

## Render Commands

### Render All Assets

```bash
./scripts/render-assets.sh
```

This:
1. Validates `assets/wallpapers/manifest.json` (schema, pairs, modes)
2. Renders all SVGs to PNG/JPEG/XPM at target sizes
3. Generates `config/includes.chroot/usr/share/aaykra/wallpapers.json`
4. Runs `--check` to verify all outputs

### Validate Only

```bash
./scripts/render-assets.sh --check
```

Checks:
- Manifest schema (version 1)
- 3 light + 3 dark wallpapers
- Reciprocal pairing
- Source files exist
- Installed paths under `/usr/share/backgrounds/aaykra/`
- All rendered outputs exist and non-empty
- `wallpapers.json` matches manifest

### Dependencies

- `rsvg-convert` (librsvg) — SVG to PNG
- `magick` (ImageMagick 7) — PNG to JPEG, rotation, XPM
- `python3` — JSON validation

Install on Debian:
```bash
sudo apt-get install librsvg2-bin imagemagick python3
```

## Wallpaper Manifest

`assets/wallpapers/manifest.json` is the **single source of truth** for wallpaper pairing.

### Schema (v1)

```json
{
  "schema": 1,
  "wallpapers": [
    {
      "id": "unique-id",
      "name": "Display Name",
      "mode": "light|dark",
      "pair": "paired-wallpaper-id",
      "source": "assets/wallpapers/source.svg",
      "installed": "/usr/share/backgrounds/aaykra/id.jpg",
      "thumbnail": "/usr/share/backgrounds/aaykra/thumbnails/id.jpg"
    }
  ]
}
```

### Rules

- Exactly 3 light + 3 dark wallpapers
- Each `pair` must be reciprocal and cross-mode
- `source` must be `.svg` in `assets/wallpapers/`
- `installed` must be `/usr/share/backgrounds/aaykra/<id>.jpg`
- `thumbnail` must be `/usr/share/backgrounds/aaykra/thumbnails/<id>.jpg`
- Defaults: `morning-current` (light), `night-current` (dark) from `config/branding.conf`

## Attribution

### Required for Redistribution

All rendered derivatives must preserve attribution:

```
Artwork by Aaykra Project, licensed under CC BY-SA 4.0
Source: https://github.com/aaykra-os/aaykra
```

### For Derivative Works

If you create a derivative distribution:

1. Replace artwork in `assets/` with your own
2. Update `manifest.json` with new wallpapers
3. Run `scripts/render-assets.sh`
4. Update `assets/LICENSE` if using different licence
5. Update `config/branding.conf` with new branding

## No Microsoft Assets

**Strict policy**: No Microsoft logos, wallpapers, sounds, icons, fonts, or theme names in this directory or any rendered output.

Aaykra is an independent project with original artwork only.

## Quality Standards

### Wallpapers

- Resolution: 3840×2160 (4K)
- Format: JPEG, quality 92
- Thumbnails: 480×270, quality 85
- Light/dark pairing for automatic theme switching

### Icons

- SVG source: 24×24 optical size (app icons), 48×48 (mark)
- PNG sizes: 24, 32, 48, 64, 128, 256
- Monochrome variant for GRUB/Plymouth/small sizes

### Boot Assets

- Plymouth spinner: 24 frames, 64×64, 15° rotation steps
- GRUB background: 1920×1080, dark gradient with mark
- Syslinux splash: 640×480, 16-color compatible
- Calamares slides: 1200×675, 16:9, dark theme

## Adding New Assets

1. Add source SVG to appropriate subdirectory
2. Update `manifest.json` (for wallpapers) or relevant config
3. Run `./scripts/render-assets.sh`
4. Run `./test.sh --static` (validates outputs)
5. Commit both source and rendered derivatives
6. Update this README if new categories added

## Validation

The static validation (`./test.sh --static`) runs `render-assets.sh --check` which verifies:

- Manifest schema v1
- 3 light + 3 dark wallpapers
- Reciprocal pairing
- Source files exist and are SVG
- Installed paths correct
- All rendered outputs exist and non-empty
- `wallpapers.json` matches manifest exactly
- 84 rendered assets present, no drift

## File Naming Conventions

| Type | Pattern | Example |
|------|---------|---------|
| Brand SVGs | `aaykra-<name>.svg` | `aaykra-mark.svg` |
| App icon SVGs | `aaykra-<name>.svg` | `aaykra-start.svg` |
| Wallpaper SVGs | `<id>.svg` | `morning-current.svg` |
| Boot SVGs | `<purpose>.svg` | `grub-background.svg` |
| Slideshow SVGs | `<nn>-<name>.svg` | `01-fast.svg` |
| Rendered PNG | `<source>.<size>.png` | `aaykra-start.48.png` |
| Rendered JPEG | `<id>.jpg` | `morning-current.jpg` |
| XPM assets | `<component>-<state>.xpm` | `close-active.xpm` |

## Version Control

- **Source SVGs**: Tracked in git (this directory)
- **Rendered derivatives**: Also tracked in git (in `config/includes.chroot/`)
- **Manifest**: Tracked in git (single source of truth)
- **Wallpapers JSON**: Generated, tracked in git (for validation)

This ensures reproducible builds without requiring render tools on build machines.