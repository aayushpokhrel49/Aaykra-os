"""
Theme management: token validation, GTK/Qt/terminal application, Firefox mode check.
"""
import json
import os
import subprocess
from pathlib import Path
from typing import Any, Dict, List, Optional

from .common import LOG, SYSTEM_TOKENS, get_xfconf, set_xfconf, get_desktop_mode, get_desktop_accent


VALID_ACCENTS = {"blue", "purple", "pink", "green", "orange", "red"}
VALID_MODES = {"light", "dark"}


def load_tokens() -> Dict[str, Any]:
    """Load design tokens from system file."""
    if SYSTEM_TOKENS.exists():
        try:
            with SYSTEM_TOKENS.open("r", encoding="utf-8") as f:
                return json.load(f)
        except (OSError, json.JSONDecodeError) as exc:
            LOG.error("Failed to load tokens: %s", exc)
    return {}


def get_accent_colors(accent: str) -> Dict[str, str]:
    """Get color values for an accent."""
    tokens = load_tokens()
    return tokens.get(accent, tokens.get("blue", {}))


def apply_gtk_theme(mode: str, accent: str) -> bool:
    """Apply GTK theme (mode + accent) via xfconf."""
    ok = True

    # Set GTK theme name
    theme = "Aaykra" if mode == "light" else "Aaykra-dark"
    ok &= set_xfconf("xsettings", "/Net/ThemeName", theme)
    ok &= set_xfconf("xsettings", "/Gtk/ThemeName", theme)

    # Set color scheme preference
    ok &= set_xfconf("xsettings", "/Gtk/ColorScheme", f"prefer-{mode}", "string")
    ok &= set_xfconf("xsettings", "/Gtk/ApplicationPreferDarkTheme", "true" if mode == "dark" else "false", "bool")

    # Accent is handled by GTK theme CSS which reads from tokens
    # We just need to ensure the theme is reloaded
    ok &= set_xfconf("aaykra", "aaykra/accent", accent)

    return ok


def apply_terminal_theme(mode: str) -> bool:
    """Apply terminal palette for mode."""
    # Terminal palette is set via xfce4-terminalrc
    # We'll write the appropriate fragment
    try:
        palette_file = Path(f"/usr/share/aaykra/theme/terminal-{mode}.rc")
        if palette_file.exists():
            # Read current terminalrc
            term_rc = Path(os.path.expanduser("~/.config/xfce4/terminal/terminalrc"))
            if term_rc.exists():
                content = term_rc.read_text(encoding="utf-8")
                # Replace ColorPalette, ColorForeground, ColorBackground, ColorCursor, ColorBold
                palette_content = palette_file.read_text(encoding="utf-8")
                # Simple replacement - in practice would need more robust parsing
                for line in palette_content.splitlines():
                    if "=" in line:
                        key, val = line.split("=", 1)
                        # Update or add
                        if key in content:
                            # Replace existing
                            import re
                            content = re.sub(rf"^{key}=.*$", line, content, flags=re.MULTILINE)
                        else:
                            content += f"\n{line}"
                term_rc.parent.mkdir(parents=True, exist_ok=True)
                term_rc.write_text(content, encoding="utf-8")
        return True
    except Exception as exc:
        LOG.error("Failed to apply terminal theme: %s", exc)
        return False


def apply_firefox_mode(mode: str) -> bool:
    """Check and apply Firefox GTK theme mode via GTK_THEME."""
    # Firefox respects GTK_THEME environment variable
    # We can't directly modify Firefox prefs without a running instance
    # But we can set the env var for new instances
    os.environ["GTK_THEME"] = f"Aaykra{'dark' if mode == 'dark' else ''}"
    return True


def apply_qt_theme(mode: str) -> bool:
    """Apply Qt theme via QT_QPA_PLATFORMTHEME."""
    # Qt uses GTK platform theme which reads from GTK settings
    # Ensure qt6-gtk-platformtheme is installed and env var set
    os.environ["QT_QPA_PLATFORMTHEME"] = "gtk3"
    return True


def apply_accent(accent: str) -> bool:
    """Apply accent color system-wide."""
    if accent not in VALID_ACCENTS:
        return False

    ok = True
    ok &= set_xfconf("aaykra", "aaykra/accent", accent)
    # GTK theme CSS uses @accent_color which is set by the theme
    # The theme's aaykra.css imports tokens based on accent
    # For now we just store the preference; theme reload handles it
    return ok


def apply_wallpaper(wallpaper_id: str, mode: str) -> bool:
    """Set desktop wallpaper for a mode."""
    try:
        wallpaper_path = f"/usr/share/backgrounds/aaykra/{wallpaper_id}.jpg"
        if not Path(wallpaper_path).exists():
            LOG.error("Wallpaper not found: %s", wallpaper_path)
            return False

        # Set for all workspaces
        for ws in range(4):
            subprocess.run([
                "xfconf-query", "-c", "xfce4-desktop",
                "-p", f"/backdrop/screen0/monitor0/workspace{ws}/image-path",
                "-t", "string", "-s", wallpaper_path
            ], capture=True, check=False)

        # Update aaykra channel
        key = "aaykra/wallpaper-light" if mode == "light" else "aaykra/wallpaper-dark"
        set_xfconf("aaykra", key, wallpaper_id)
        return True
    except Exception as exc:
        LOG.error("Failed to apply wallpaper: %s", exc)
        return False


def apply_theme(mode: str, accent: str, wallpaper_light: str = None, wallpaper_dark: str = None) -> bool:
    """Apply complete theme (mode, accent, wallpapers)."""
    if mode not in VALID_MODES or accent not in VALID_ACCENTS:
        return False

    ok = True
    ok &= apply_gtk_theme(mode, accent)
    ok &= apply_terminal_theme(mode)
    ok &= apply_firefox_mode(mode)
    ok &= apply_qt_theme(mode)
    ok &= apply_accent(accent)

    if wallpaper_light:
        ok &= apply_wallpaper(wallpaper_light, "light")
    if wallpaper_dark:
        ok &= apply_wallpaper(wallpaper_dark, "dark")

    # Update aaykra channel
    ok &= set_xfconf("aaykra", "aaykra/mode", mode)
    ok &= set_xfconf("aaykra", "aaykra/accent", accent)

    return ok


def validate_tokens() -> bool:
    """Validate that tokens.json has required structure."""
    tokens = load_tokens()
    required = ["light", "dark"] + list(VALID_ACCENTS)
    for key in required:
        if key not in tokens:
            LOG.error("Missing token section: %s", key)
            return False
    return True


def load_tokens() -> Dict[str, Any]:
    """Load design tokens from system file."""
    if SYSTEM_TOKENS.exists():
        try:
            with SYSTEM_TOKENS.open("r", encoding="utf-8") as f:
                return json.load(f)
        except (OSError, json.JSONDecodeError) as exc:
            LOG.error("Failed to load tokens: %s", exc)
    return {}