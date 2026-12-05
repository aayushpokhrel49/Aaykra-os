# Aaykra design system — "Aurora"

Version 1.0. This is the single visual source of truth for the desktop, installer, greeter, boot splash, and first-run apps. It is deliberately small: one accent at a time, one 4 px spacing grid, one icon family, one cursor family, and two modes. The goal is not to imitate Windows pixel-for-pixel; it is to make a Windows user's first ten minutes feel obvious while producing a quieter, more consistent desktop.

---

## 1. Principles

1. **Familiar geometry, calmer surface.** Bottom panel, Start/search at the left or center, tray at the right, double-click files, Win-key shortcuts. No new interaction model to learn.
2. **One accent, used sparingly.** Accent marks selection, focus, switches, progress, and primary actions. Everything else is neutral. No rainbow of category colors.
3. **Quiet chrome.** Flat toolbars, 1 px borders, soft shadows, no gradients on controls, no glass effects except a lightly translucent panel.
4. **Readable first.** Inter at 10 pt with generous line height; AA contrast; visible keyboard focus; no 8 px gray text.
5. **Fast feels premium.** 120–180 ms transitions, no bounce, no blur by default, no background web content.
6. **Consistency beats novelty.** GTK, Qt, terminal, browser, installer, and greeter use the same tokens. If a platform cannot follow a token (Flatpak sandbox, Qt edge case), document it instead of faking it.
7. **Original assets only.** No Microsoft wallpapers, icons, sounds, fonts, logos, or theme names.

---

## 2. Brand

### 2.1 Name and voice

- **Name:** Aaykra
- **Wordmark:** `aaykra` lowercase, Inter SemiBold, letter-spacing −0.02 em.
- **Tagline:** *Familiar. Fast. Yours.*
- **Release:** 1.0 "Aurora".
- **Voice:** plain, direct, sentence case. "Install Aaykra", "Check for updates", "Task Manager". No exclamation marks, no "revolutionary", no fake enthusiasm.
- **Do not:** call the theme "Fluent", "Windows", "Win11", "WhiteSur", or use a four-pane window mark.

### 2.2 Logo concept — "Open A"

An original geometric mark: a rounded **A**-shaped arch, cut by a single horizon line, with the counter opening to the right like a door. It reads as an A at small sizes and as an opening/window at large sizes. It is not a four-square window, not a flag, and not a Microsoft logo derivative.

Construction:

- 48×48 viewBox, 4 px safe margin.
- Two strokes: an outer arch and an inner cut; 6 px stroke at 48, rounded caps.
- Horizon line at 60% height, 2 px, accent.
- Gradient: Aaykra Blue `#2E6BE6` → Aurora Teal `#0E7C72`, 135°.
- Monochrome version: currentColor for GRUB/Plymouth fallback.
- App icon: mark on a `#0D1117` rounded square (22% radius) for dark contexts; on white for light contexts.
- Minimum size: 16 px. At 16 px use the monochrome mark, no gradient.

Deliverables in Stage 3: `aaykra-mark.svg`, `aaykra-mark-mono.svg`, `aaykra-wordmark.svg`, rendered PNGs for Calamares/Plymouth/GRUB, and an SVG app icon. All original, CC BY-SA 4.0.

### 2.3 Wallpapers

Six original abstract fields, no logos baked in, no text. Designed for icon legibility, not just screenshots.

| # | Name | Mode | Idea |
|---|---|---|---|
| 1 | Morning Current | Light | Warm paper-gray field with a slow blue ribbon crossing lower right |
| 2 | Paper Sky | Light | Pale mineral gradient with soft overlapping translucent arcs |
| 3 | Dawn Grid | Light | Very subtle 64 px grid fading into a warm horizon; low contrast behind desktop icons |
| 4 | Night Current | Dark | Graphite field with a deep blue/teal aurora ribbon; default dark wallpaper |
| 5 | Graphite Bloom | Dark | Charcoal with a single violet-rose radial bloom, mostly off-canvas |
| 6 | Deep Orbit | Dark | Near-black navy with thin orbital arcs, 8% opacity, for OLED/low-light |

- Source: hand-authored SVG (gradients, paths, no raster stock).
- Render: 3840×2160 JPEG, quality 92, sRGB. JPEG chosen because it is universally supported by xfdesktop/slick-greeter and keeps the ISO small.
- Light wallpapers keep the top-left quadrant (desktop icons) between 35% and 70% luminance, with no high-frequency detail, so white icon labels with shadow remain readable.
- No Microsoft "Bloom", no Windows 11 wallpaper geometry, no copied color fields.

---

## 3. Color tokens

### 3.1 Core palette

#### Light

| Token | Hex / value | Use |
|---|---|---|
| `canvas` | `#F4F6F9` | Desktop/window background |
| `surface` | `#FFFFFF` | Cards, menus, inputs, content |
| `surface_alt` | `#EDF0F5` | Sidebars, secondary panels, pressed rows |
| `surface_hover` | `#E6EBF2` | Hover state for neutral rows |
| `border` | `#DCE2EA` | 1 px separators and input borders |
| `border_strong` | `#C3CDDA` | Emphasized dividers, unfocused controls |
| `text` | `#14181F` | Primary text (17.8:1 on white) |
| `text_secondary` | `#596575` | Secondary text (5.9:1 on white) |
| `text_tertiary` | `#657181` | Metadata, disabled-adjacent labels (≈4.9:1 on white) |
| `text_disabled` | `#8A94A3` | Disabled only (contrast exempt) |
| `text_inverse` | `#FFFFFF` | On accent/destructive fills |
| `accent` | `#2E6BE6` | Selection, focus, primary fill |
| `accent_hover` | `#255BC7` | Hover on primary |
| `accent_pressed` | `#1E4BA8` | Pressed primary |
| `accent_soft` | `#E9F1FF` | Selected row background, soft badges |
| `accent_text` | `#1F55C4` | Accent text/links on light surfaces (6.7:1) |
| `on_accent` | `#FFFFFF` | Text on accent (4.8:1) |
| `success` | `#16794F` | Success text/icons (5.4:1) |
| `success_soft` | `#E6F6EE` | Success badge |
| `warning` | `#A35F00` | Warning text/icons (5.0:1) |
| `warning_soft` | `#FFF4E0` | Warning badge |
| `danger` | `#B9382D` | Destructive text/icons (5.7:1) |
| `danger_soft` | `#FDECEA` | Error badge |
| `focus` | `#2E6BE6` | 2 px focus ring |
| `panel` | `rgba(255,255,255,0.88)` | Light panel/taskbar |
| `panel_border` | `#DCE2EA` | Panel top border |
| `shadow` | `rgba(9,12,17,0.10)` | Elevation tint |

#### Dark

| Token | Hex / value | Use |
|---|---|---|
| `canvas` | `#0D1117` | Desktop/window background |
| `surface` | `#151B23` | Cards, menus, inputs |
| `surface_alt` | `#1B2430` | Sidebars, secondary panels |
| `surface_hover` | `#222D3B` | Hover state |
| `border` | `#283343` | 1 px separators |
| `border_strong` | `#3A4759` | Emphasized dividers |
| `text` | `#F1F5F9` | Primary text (15.8:1 on surface) |
| `text_secondary` | `#A6B3C4` | Secondary text (8.1:1) |
| `text_tertiary` | `#7E8B9C` | Metadata (5.0:1) |
| `text_disabled` | `#586575` | Disabled only |
| `text_inverse` | `#0D1117` | On light fills |
| `accent` | `#2E6BE6` | Primary fill (white text 4.8:1) |
| `accent_hover` | `#4A82F0` | Hover fill |
| `accent_pressed` | `#255BC7` | Pressed fill |
| `accent_soft` | `rgba(46,107,230,0.18)` | Selected row background |
| `accent_text` | `#6FA3FF` | Links/focus on dark (6.9:1) |
| `on_accent` | `#FFFFFF` | Text on accent |
| `success` | `#4ED39A` | Success (9.2:1) |
| `success_soft` | `rgba(78,211,154,0.14)` | Success badge |
| `warning` | `#F2B84B` | Warning (9.7:1) |
| `warning_soft` | `rgba(242,184,75,0.14)` | Warning badge |
| `danger` | `#FF7B72` | Destructive (6.9:1) |
| `danger_soft` | `rgba(255,123,114,0.14)` | Error badge |
| `focus` | `#6FA3FF` | Focus ring |
| `panel` | `rgba(13,17,23,0.88)` | Dark panel/taskbar |
| `panel_border` | `#283343` | Panel top border |
| `shadow` | `rgba(0,0,0,0.40)` | Elevation tint |

Never use pure black `#000` or pure white `#FFF` as a full-window background in dark mode; the surface stack above keeps depth without OLED smearing.

### 3.2 Accent families

One accent is active at a time. Filled controls always use the **base** accent with white text (all pass 4.5:1). Text/links on dark use the **dark_text** variant. Soft is derived at 10% (light) / 18% (dark) over the surface.

| Name | Base (fill) | Dark-mode text/link | White-on-base contrast |
|---|---|---|---|
| Aaykra Blue (default) | `#2E6BE6` | `#6FA3FF` | 4.81:1 |
| Aurora Teal | `#0E7C72` | `#5FD0C4` | 5.07:1 |
| Violet | `#6D4AE0` | `#B7A4FF` | 5.67:1 |
| Rose | `#B83263` | `#F29BB8` | 5.72:1 |
| Amber | `#A35F00` | `#E8B45C` | 5.01:1 |
| Forest | `#16794F` | `#63D6A4` | 5.41:1 |

Rules:

- Primary buttons, selected tabs, toggles, sliders, progress, focus rings, running-app indicators: accent.
- Destructive actions never use the accent; use `danger`.
- Status colors are never used as decoration.
- The accent does **not** recolor wallpapers, Papirus folders, or third-party brand icons.
- The theme generator computes hover/pressed by mixing toward black/white and verifies white-text contrast at build time. It refuses an accent that cannot reach 4.5:1 with white.

### 3.3 GTK named-color mapping

GTK3 uses `@define-color`; libadwaita/GTK4 uses accent/window/view tokens. The generated theme defines both sets so third-party GTK3 apps inherit the palette without a full custom theme.

```css
/* Aaykra Blue, light. Generated values change per mode/accent. */
@define-color accent_bg_color #2E6BE6;
@define-color accent_fg_color #FFFFFF;
@define-color accent_color #1F55C4;

@define-color window_bg_color #F4F6F9;
@define-color window_fg_color #14181F;
@define-color view_bg_color #FFFFFF;
@define-color view_fg_color #14181F;
@define-color headerbar_bg_color #FFFFFF;
@define-color headerbar_fg_color #14181F;
@define-color headerbar_border_color #DCE2EA;
@define-color sidebar_bg_color #EDF0F5;
@define-color sidebar_fg_color #14181F;
@define-color card_bg_color #FFFFFF;
@define-color card_fg_color #14181F;
@define-color popover_bg_color #FFFFFF;
@define-color popover_fg_color #14181F;

@define-color theme_bg_color #F4F6F9;
@define-color theme_fg_color #14181F;
@define-color theme_base_color #FFFFFF;
@define-color theme_text_color #14181F;
@define-color theme_selected_bg_color #2E6BE6;
@define-color theme_selected_fg_color #FFFFFF;
@define-color insensitive_bg_color #EDF0F5;
@define-color insensitive_fg_color #8A94A3;
@define-color borders #DCE2EA;

@define-color success_color #16794F;
@define-color warning_color #A35F00;
@define-color error_color #B9382D;
@define-color destructive_bg_color #B9382D;
@define-color destructive_fg_color #FFFFFF;
```

Mapping is intentionally thin. Do not fork all of Adwaita; fork only named colors plus the small component overlay. This keeps security/theme updates coming from Debian and avoids a 200 KB unmaintainable stylesheet.

Qt applications use `QT_QPA_PLATFORMTHEME=gtk3` with `qt6-gtk-platformtheme`, so they inherit the GTK palette, font, and dark preference. Calamares is the only installed Qt application and it is Qt6/KF6. If a Qt app ignores the platform theme, it still receives the correct font and a Fusion palette generated from the same tokens.

---

## 4. Typography

| Role | Family | Size / weight | Line height | Use |
|---|---|---|---|---|
| UI default | Inter | 10 pt / 400 | 1.45 | Labels, menus, dialogs |
| UI medium | Inter | 10 pt / 500 | 1.4 | Buttons, selected items |
| UI semibold | Inter | 10 pt / 600 | 1.35 | Panel clock, section headers |
| Window title | Inter | 10 pt / 600 | 1.2 | xfwm4 titlebar, GTK headerbar |
| Caption | Inter | 9 pt / 400 | 1.35 | Metadata, helper text |
| Heading | Inter | 14 pt / 600 | 1.25 | Page headings |
| Display | Inter | 22 pt / 600 | 1.15 | Welcome hero only |
| Monospace | JetBrains Mono | 10 pt / 400 | 1.45 | Terminal, code |
| Fallback | Noto Sans | — | — | Non-Latin scripts |
| CJK fallback | Noto Sans CJK | — | — | Chinese/Japanese/Korean |
| Emoji | Noto Color Emoji | — | — | Emoji |

Rationale:

- Inter at 10 pt is closer to Segoe UI's optical size than 11 pt and leaves room for 34 px controls.
- Noto Sans/CJK is included so a Windows switcher does not see tofu on a local-language page.
- JetBrains Mono is legible at small sizes and has a friendly, non-military look.
- No Segoe UI, no Calibri, no Microsoft fonts.

Fontconfig defaults: Inter → Noto Sans → Noto Sans CJK → sans-serif; monospace: JetBrains Mono → Noto Sans Mono → monospace. Antialias on, slight hinting, RGB subpixel, LCD filter default. DPI follows Xfce/Xsettings; no forced 96 DPI.

---

## 5. Spacing, shape, elevation, motion

### 5.1 Spacing scale (4 px grid)

| Token | px | Typical use |
|---|---:|---|
| `space-1` | 4 | Icon-to-label gap, tight inset |
| `space-2` | 8 | Control inner padding, list row gap |
| `space-3` | 12 | Card gap, button horizontal padding |
| `space-4` | 16 | Standard padding, popover inset |
| `space-5` | 20 | Dialog content |
| `space-6` | 24 | Page margin, welcome content |
| `space-8` | 32 | Section separation |
| `space-10` | 40 | Large section separation |
| `space-12` | 48 | Hero/page top |
| `space-16` | 64 | Empty-state breathing room |

No arbitrary 5/7/13 px values. Hairline borders are 1 px and not part of the spacing scale.

### 5.2 Sizes and radii

| Token | Value | Use |
|---|---|---|
| `control-sm` | 28 px | Compact toolbar buttons |
| `control-md` | 34 px | Default button/input/row height |
| `control-lg` | 40 px | Primary action, welcome |
| `hit-min` | 32 px | Minimum pointer target |
| `radius-xs` | 4 px | Badges, tiny chips |
| `radius-sm` | 6 px | Tooltips, inline tags |
| `radius-md` | 8 px | Buttons, inputs, list rows, tabs |
| `radius-lg` | 10 px | Cards, grouped controls |
| `radius-xl` | 12 px | Menus, popovers, windows, quick settings |
| `radius-pill` | 999 px | Switches, pills |
| `panel-height` | 44 px | Taskbar |
| `titlebar` | 40 px | xfwm4 titlebar and GTK headerbar |
| `sidebar` | 212 px | Welcome/settings sidebar |

Windows are 12 px rounded. Controls are 8 px. Do not round full-window maximized/tiled edges; picom's 12 px corner radius is invisible at screen edges and disabled for fullscreen. Avoid 20–30 px "bubble" radii; they read as a mobile UI on desktop.

### 5.3 Elevation

| Level | Shadow | Use |
|---|---|---|
| 1 | `0 1px 2px rgba(9,12,17,.06), 0 1px 3px rgba(9,12,17,.08)` | Panel, inline cards |
| 2 | `0 4px 12px rgba(9,12,17,.10), 0 1px 3px rgba(9,12,17,.08)` | Menus, tooltips |
| 3 | `0 12px 32px rgba(9,12,17,.16), 0 4px 8px rgba(9,12,17,.08)` | Dialogs, quick settings, welcome |
| Dark | Increase alpha to .28/.36/.48 and keep 1 px border `#283343` | Depth without glow |

No colored glows except the focus ring. No drop shadows on text except desktop icon labels and the panel clock (subtle, 1 px).

### 5.4 Motion

| Token | Duration | Easing | Use |
|---|---|---|---|
| `motion-fast` | 120 ms | `cubic-bezier(.2,0,0,1)` | Hover, press, switch thumb |
| `motion-base` | 180 ms | `cubic-bezier(.2,0,0,1)` | Menus, popovers, page fade |
| `motion-slow` | 240 ms | `cubic-bezier(.2,0,0,1)` | Welcome page transition, dialog |
| picom fade | 160 ms | linear | Window open/close |
| panel | none | — | No sliding panel animation |
| boot | 600 ms | ease-out | Plymouth logo fade-in only |

- No bounce, spring, wobble, or parallax.
- Respect `AAYKRA_REDUCE_MOTION=1` and GTK's `gtk-enable-animations=false`: custom apps skip page transitions, picom fade can be disabled, and the quick-settings popup appears instantly.
- Blur is off by default. If enabled manually, it is a single 6 px dual-kawase blur on menus only, never behind text-heavy windows.

---

## 6. Components

### 6.1 Panel (taskbar)

```
bottom, centered (default):
[ expand ] [Start] [ dock: Files · Browser · Terminal · Software · running ] [ expand ] [Quick] [vol] [net] [bt] [battery] [notifications] [clock] [show desktop]
```

- Height 44 px; background `panel`, 1 px edge border `panel_border` (top on a bottom panel, bottom on a top panel); no outer radius.
- Start button: 32×32, Aaykra mark 24 px, hover 6 px radius, tooltip "Start".
- Dock buttons: 30×32 icon area, 6 px radius, 4 px gap; running indicator 3×12 px accent pill at bottom; active window background `surface_hover`.
- Tray icons: 18 px, 2 px spacing; no labels.
- Clock: `HH:MM` (24 h by default, locale-aware), 10 pt semibold; tooltip shows the full date. v1 has no calendar flyout.
- Quick settings: sliders/tune glyph, 18 px, opens the popup.
- Show desktop: 6 px sliver at the far right, hover accent-soft.
- Center alignment is optical, not mathematical: XFCE distributes free space around the Start/dock group; the tray remains anchored right. The Welcome app explains this as "center" and offers "left" for exact Windows 10 placement.
- Panel is translucent (`panel` alpha .88); behind it, wallpaper remains slightly visible. If compositing is unavailable, the panel falls back to the opaque equivalent (`#F7F8FA` / `#0D1117`).

### 6.2 Start menu (Whisker)

- Width 420 px; header with Aaykra mark, search field (34 px, 8 px radius), and power/settings buttons.
- Left column: favorites, 48 px rows, 28 px icons.
- Right column: categories, then recent files (max 6).
- Search filters apps + recent files; Enter launches the first result.
- Footer: user avatar/name, Lock, Log Out, Restart, Shut Down. Power actions use icons + labels, not color-only.
- No web results, no "recommended" ads, no news.
- Default favorites: Files, Firefox, Terminal, Software, Control Panel. The live-only Install Aaykra entry is searchable and appears on the live Desktop but is not pinned, so no stale favorite survives installation.
- Default pinned: Files, Firefox, Terminal, Software. Running apps are added by docklike, not by duplicating pinned launchers.

### 6.3 Quick settings popup

- 360 px wide, 12 px radius, 16 px padding, elevation 3; opens anchored above the panel button (bottom panel) or below (top panel).
- 2×2 toggle tiles (156×64): Wi-Fi, Bluetooth, Night light, Dark mode. Each tile has a 20 px icon, 10 pt medium label, 9 pt status line, and an accent switch/state fill.
- Volume row: mute button + 4 px slider + percentage. Uses `wpctl`.
- Brightness row: 4 px slider + percentage; hidden when no backlight.
- Battery row: percentage + time remaining; hidden on desktops.
- Footer: Control Panel, Lock, Power. No "airplane mode" tile in v1 (covered by Wi-Fi/Bluetooth toggles).
- Wi-Fi tile toggles the radio; the connection picker stays in nm-applet's tray menu, which is one click away. The popup does not reimplement a network list or editor.
- Bluetooth tile toggles the adapter; status line opens Blueman.
- Night light uses gammastep 3500 K; toggle persists. No geolocation.
- Dark mode is a single switch; applies immediately to GTK/Qt/terminal/browser, with a note that Firefox may need a restart.
- Click outside or Escape closes. No taskbar entry, no focus stealing on login.

### 6.4 Buttons and inputs

- Default button: 34 px, 12 px horizontal padding, 8 px radius, surface + 1 px border, 10 pt medium, hover surface_hover, pressed surface_alt.
- Primary: accent fill, white text, no border; hover accent_hover; pressed accent_pressed; disabled 40% opacity.
- Destructive: danger text on transparent, danger fill only for the final confirmation.
- Focus: 2 px `focus` ring, 2 px offset; never remove outline without replacement.
- Input: 34 px, 8 px radius, 1 px border, 12 px padding; focus border accent + 3 px accent-soft halo.
- Switch: 42×24, pill, 2 px inset; off surface_alt + border, on accent; thumb 18 px white with 1 px shadow; 120 ms.
- Slider: 4 px track `border`, filled accent, 16 px thumb surface with 1 px border and shadow; 180 ms.
- Checkbox/radio: 18 px, 4 px radius (radio pill), accent when checked, white glyph.

### 6.5 Menus, popovers, tooltips

- Menus/popovers: 12 px radius, 8 px vertical padding, 6 px item inset, 34 px rows, 8 px item radius, elevation 2; separators 1 px border with 8 px margin.
- Tooltip: dark surface `#151B23` in both modes (or light surface in light mode with border), 6 px radius, 9 pt, 6×8 padding, 500 ms delay, no arrow.
- Context menus match menus; destructive item uses danger text and sits after a separator.

### 6.6 Dialogs and notifications

- Dialog: 12 px radius, 24 px padding, title 14 pt semibold, body 10 pt, buttons right-aligned with primary last (Linux/GTK convention; Windows puts primary first, but GTK consistency wins).
- Notification: 360 px, 12 px radius, 2 px accent left edge only for system-level notices; app icon 32 px, title 10 pt semibold, body 9 pt, actions as text buttons; top-right; 8 s default; no sound except critical battery.
- Do Not Disturb: available from the notification plugin menu; not a separate daemon.

### 6.7 File manager (Thunar)

- Toolbar 40 px: back/forward, breadcrumb path, search, view toggle, menu.
- Sidebar 200 px: Places, Devices, Network; 8 px selected radius; accent-soft selection.
- Main view: details by default; folders first; 32 px rows; 16 px symbolic icons in list, 48 px thumbnails in icon view; thumbnails via tumbler.
- Tabs: 34 px, close on middle click, Ctrl+T/Ctrl+W.
- Breadcrumb: clickable path segments; Ctrl+L reveals editable path.
- Image preview side pane: toggle in View → Side Pane; remembers width. This is the only preview pane in v1; no PDF/video preview pane.
- Context menu: Open, Open With, Cut/Copy/Paste, Rename, Move to Trash, Properties; "Open Terminal Here" added by `thunar` action.
- Delete permanently is available but secondary; Trash is the default.

### 6.8 Control Panel and Task Manager

- Control Panel: xfce4-settings-manager grid, 3 columns at 960 px, 32 px category icons, 10 pt labels; shown as "Control Panel" in the menu. The stock Settings Manager entry is hidden.
- Task Manager: xfce4-taskmanager; columns Process, User, CPU, Memory, State; 10 pt; no graphs by default; confirmation before terminating a process.
- Settings pages remain native XFCE dialogs; do not wrap them in a custom shell.

### 6.9 Welcome app

- 960×640, 12 px radius, elevation 3, sidebar 212 px, content 24 px padding.
- Header 48 px: Aaykra mark + wordmark left; live mode shows a persistent "Install Aaykra" primary button; close button right.
- Sidebar: Welcome, Appearance, Drivers, Apps, Switch from Windows, About. 36 px rows, 8 px radius, 20 px icons.
- Content max width 640 px; 24 px page padding; headings 14 pt semibold; body 10 pt; no centered paragraphs.
- Appearance: taskbar position (Bottom/Top), alignment (Left/Center), mode (Light/Dark), accent swatches (6), wallpaper thumbnails (6) with a "paired for mode" hint.
- Drivers: hardware summary (GPU, Wi-Fi, CPU), status chips, install buttons, restart reminder. Disabled on live with copy: "Install Aaykra first to add drivers permanently."
- Apps: 2-column cards, 48 px icons, name + one-line description, checkboxes, "Install selected" with progress; Flathub status; no proprietary promotion. Disabled on live with the same "Install Aaykra first" explanation as Drivers, because Flatpak installs in the live session are discarded.
- Switch from Windows: two-column table, searchable/filterable, with exact Aaykra path and shortcut.
- About: logo, version, base, kernel, "No telemetry. No ads.", licences/source links.
- Empty/error states: inline banner, plain-language cause and next step; never a silent failure.
- No pagination, no carousel, no confetti. One task per page.

### 6.10 Calamares, greeter, boot

- Calamares: same dark surface, 12 px cards, accent progress; left step rail 220 px; brand mark top-left; slideshow uses original wallpaper fields and three product truths (Fast, Familiar, Yours), not feature checklists.
- Slick greeter: full-bleed Night Current wallpaper, Aaykra mark in the greeter header, centered user card, 12 px input radius, accent focus; clock top-right; power controls bottom-right. Dark regardless of desktop mode. Exact widget placement follows slick-greeter's grid and is verified at Stage 6.
- Plymouth: `#0D1117` background, centered mark 96 px, 24 px accent spinner (24 frames), no text except a 9 pt "Starting Aaykra" after 3 s; fade in 600 ms.
- GRUB: `#0D1117` background, mark 48 px, menu 10 pt; selected row accent-soft with accent left bar; 5 s timeout; no Windows/Microsoft artwork; entries "Start Aaykra", "Start Aaykra (safe graphics)", "Install Aaykra".

---

## 7. Dark/light behavior

| Surface | Light | Dark |
|---|---|---|
| GTK3 theme | `Aaykra` (Adwaita copy + overlay) | `Aaykra-dark` |
| GTK4/libadwaita | `color-scheme=default`, accent tokens | `color-scheme=prefer-dark`, accent tokens |
| xfwm4 | `Aaykra` | `Aaykra-dark` |
| Icons | Papirus | Papirus-Dark |
| Cursor | DMZ-White | DMZ-White |
| Panel | white 88% | graphite 88% |
| Terminal | light palette below | dark palette below |
| Firefox | GTK light; `prefers-color-scheme` auto | GTK dark; auto |
| Qt | GTK platform theme | GTK platform theme |
| Greeter/lock | fixed dark | fixed dark |
| Flatpak | portal dark/light | portal dark/light; accent not guaranteed |

### Terminal palettes

Light:

```
background #FFFFFF   foreground #14181F   cursor #2E6BE6
black #14181F  red #B9382D  green #16794F  yellow #8A5000
blue #2E6BE6   magenta #6D4AE0  cyan #0E7C72  white #DCE2EA
bright black #657181  bright red #D14A3E  bright green #1F9A63
bright yellow #A35F00  bright blue #4A82F0  bright magenta #8A6BEA
bright cyan #14968A  bright white #FFFFFF
```

Dark:

```
background #0D1117   foreground #F1F5F9   cursor #6FA3FF
black #151B23  red #FF7B72  green #4ED39A  yellow #F2B84B
blue #6FA3FF   magenta #B7A4FF  cyan #5FD0C4  white #DCE2EA
bright black #7E8B9C  bright red #FF9A93  bright green #7BE3B4
bright yellow #FFD07A  bright blue #9BC1FF  bright magenta #CDBEFF
bright cyan #8AE3D9  bright white #FFFFFF
```

### One-click switch contract

`aaykra-theme mode light|dark` must update, in order:

1. xfconf `xsettings/Net/ThemeName`, `Net/IconThemeName`, `Net/CursorThemeName`.
2. xfconf `xfwm4/general/theme`.
3. gsettings `org.gnome.desktop.interface color-scheme` and `gtk-theme` (for GTK4/portal consumers).
4. Generated `~/.config/gtk-3.0/gtk.css` and `~/.config/gtk-4.0/gtk.css` accent/mode tokens.
5. Terminal palette file (new terminals; existing terminals may need a new tab).
6. Firefox follows GTK through the system `layout.css.prefers-color-scheme.content-override=2` setting. The CLI does not rewrite a live profile; it reports that an already-open Firefox may need restarting.
7. Panel background RGBA and wallpaper pair (if the user has not pinned an independent wallpaper).
8. Qt apps via GTK platform theme; no per-app config rewrite.

Failures must be reported inline, not with a modal error for each app. The CLI exits non-zero if a required xfconf write fails.

---

## 8. Iconography and cursor

- **Icons:** Papirus (GPL-3.0), only `Papirus` and `Papirus-Dark` installed after cleanup. MIME icons 16/24/32, app icons 32/48/64. No mixing with Adwaita app icons except fallbacks.
- **Panel:** use icon-theme icons at 18 px; symbolic monochrome is not required because Papirus remains legible on both panel modes.
- **Custom icons:** Aaykra start mark, Install, Welcome, Software, Quick Settings, Control Panel. These are original SVG plus PNGs from 24 to 256 px, same stroke weight as Papirus (2 px at 24).
- **Cursor:** DMZ-White, 24 px, default X cursor; text cursor 16 px. No animated cursors, no oversized 48 px pointer.
- **Brand icons:** Firefox, Thunderbird, LibreOffice, etc. remain their own trademarks inside Papirus/desktop files; no recoloring, no counterfeit logos.

---

## 9. Accessibility

- Minimum AA contrast for all text; verified pairs are in §3. Tertiary text is not used for essential instructions.
- Keyboard focus is always visible: 2 px accent ring, 2 px offset; panel buttons and custom app controls included.
- All custom app controls have accessible names and roles; toggles expose state; sliders expose value text; page changes announce the heading via ATK.
- No color-only meaning: toggles include on/off text, battery includes percentage, errors include icon + text.
- Minimum pointer target 32 px; primary controls 34–40 px.
- Font scaling 1.0 by default; layouts use wrapping and min-widths, not fixed heights for text blocks. Test at 1.25 and 1.5.
- High-contrast fallback: Adwaita HighContrast remains installed/available; custom apps respect system colors where possible.
- Reduce motion: honor the environment variable and GTK animation setting; disable picom fade when requested.
- The welcome app is fully operable with Tab/Shift+Tab/Enter/Space/Escape.

---

## 10. Copy and Windows-to-Aaykra mapping

| Windows concept | Aaykra label | Where |
|---|---|---|
| Start | Start | Panel button, Super |
| Search | Search | Whisker field |
| File Explorer | Files | Panel, menu, Super+E |
| Settings or Control Panel | Control Panel | Whisker, Super+I |
| Task Manager | Task Manager | Ctrl+Shift+Esc, Super+Shift+Esc |
| Notification center | Notifications | Tray plugin |
| Quick settings | Quick settings | Panel button, Super+A |
| Show desktop | Show desktop | Super+D, far-right sliver |
| Lock | Lock | Super+L, Start menu |
| Screenshot | Screenshot | Super+Shift+S, Print |
| Snap | Snap left/right/quarter | Super+arrows, drag to edge/corner |
| Recycle Bin | Trash | Desktop/Thunar |
| This PC | Home / Filesystem | Thunar sidebar |
| Device Manager | Hardware / Drivers | Welcome → Drivers |
| Windows Update | Updates | Software store; security updates automatic |
| Microsoft Store | Software | GNOME Software + Flathub |
| Alt+Tab | Switch windows | Alt+Tab; Super+Tab fallback |

Rules:

- Use "Files" in UI, not "Thunar"; "Software", not "GNOME Software"; "Control Panel", not "Settings Manager".
- Technical package names appear only in logs/about details.
- The cheat sheet may say "Windows" for comparison; it must not use Microsoft logos.

---

## 11. Implementation constraints

- **No full third-party GTK theme.** The Aaykra GTK theme is a thin overlay on Debian's Adwaita: copy the Adwaita directory at build time, replace named colors, add a small CSS file for radii/borders/focus. This keeps updates, accessibility, and app compatibility.
- **No gradient UI chrome.** Gradients are for wallpaper/logo/boot art only.
- **No custom compositor effects that break screen sharing, video, or games.** Picom unredirects fullscreen windows; blur off; no wobbly windows.
- **No theme-dependent logic in the installer.** Calamares uses its own QSS built from the same tokens; it must work if the desktop theme switch is never run.
- **No web fonts, no remote assets at runtime.** All fonts, icons, and wallpapers ship in the ISO.
- **No dark-pattern onboarding.** Welcome has a visible Skip/Close; no "accept all" bundle; driver/app installs are explicit.
- **No accent on system status.** Battery low stays warning/red regardless of accent.

---

## 12. Asset checklist for Stage 3

| Asset | Format | Sizes | License |
|---|---|---|---|
| Aaykra mark | SVG + PNG | SVG at 16–256; PNG 96, 256 | CC BY-SA 4.0 |
| Aaykra wordmark | SVG | vector | CC BY-SA 4.0 |
| App icons (Welcome, Install, Software, Quick Settings, Control Panel) | SVG + PNG | SVG + PNG 24–256 | CC BY-SA 4.0 |
| Wallpapers | JPEG | 3840×2160 | CC BY-SA 4.0 |
| Plymouth logo/spinner | PNG | 96, 24 frames 64×64 | CC BY-SA 4.0 |
| GRUB background/logo | PNG | 1920×1080, 48 | CC BY-SA 4.0 |
| Calamares background/slides | JPG/PNG | 1920×1080, 1200×675 | CC BY-SA 4.0 |
| Slick greeter background | JPEG | 3840×2160 | CC BY-SA 4.0 |
| xfwm4 theme assets | XPM + themerc | 1x, scaled by xfwm4 for HiDPI | GPL-3.0-or-later (original) |

All original assets must include source SVG and a `LICENSE` note in `assets/`. Rendered derivatives are generated by `scripts/render-assets.sh` and committed or built deterministically.
