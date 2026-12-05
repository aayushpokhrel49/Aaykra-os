"""
Branding configuration loader.
Reads /usr/share/aaykra/branding.json for runtime machine-readable branding.
"""
import json
from pathlib import Path
from typing import Any, Dict, Optional

from .common import LOG, SYSTEM_BRANDING

_BRANDING: Optional[Dict[str, Any]] = None


def load_branding() -> Dict[str, Any]:
    """Load and cache branding configuration."""
    global _BRANDING
    if _BRANDING is None:
        if SYSTEM_BRANDING.exists():
            try:
                with SYSTEM_BRANDING.open("r", encoding="utf-8") as f:
                    _BRANDING = json.load(f)
            except (OSError, json.JSONDecodeError) as exc:
                LOG.error("Failed to load branding: %s", exc)
                _BRANDING = {}
        else:
            LOG.warning("Branding file not found: %s", SYSTEM_BRANDING)
            _BRANDING = {}
    return _BRANDING


def get_product_name() -> str:
    """Get product name."""
    return load_branding().get("name", "Aaykra")


def get_version() -> str:
    """Get product version."""
    return load_branding().get("version", "1.0")


def get_codename() -> str:
    """Get product codename."""
    return load_branding().get("codename", "Aurora")


def get_debian_version() -> str:
    """Get Debian base version."""
    return load_branding().get("debian_version", "13.8")


def get_debian_suite() -> str:
    """Get Debian suite name."""
    return load_branding().get("debian_suite", "trixie")


def get_architecture() -> str:
    """Get architecture."""
    return load_branding().get("architecture", "amd64")


def get_homepage() -> str:
    """Get project homepage URL."""
    return load_branding().get("homepage", "https://github.com/aaykra-os/aaykra")


def get_bug_report_url() -> str:
    """Get bug report URL."""
    return load_branding().get("bug_report_url", "https://github.com/aaykra-os/aaykra/issues")


def get_support_url() -> str:
    """Get support/discussions URL."""
    return load_branding().get("support_url", "https://github.com/aaykra-os/aaykra/discussions")


def get_live_user() -> str:
    """Get live session username."""
    return load_branding().get("live_user", {}).get("username", "aaykra")


def get_live_user_fullname() -> str:
    """Get live session user full name."""
    return load_branding().get("live_user", {}).get("fullname", "Aaykra")


def get_default_locale() -> str:
    """Get default locale."""
    return load_branding().get("defaults", {}).get("locale", "en_US.UTF-8")


def get_default_timezone() -> str:
    """Get default timezone."""
    return load_branding().get("defaults", {}).get("timezone", "Etc/UTC")


def get_default_keyboard_model() -> str:
    """Get default keyboard model."""
    return load_branding().get("defaults", {}).get("keyboard_model", "pc105")


def get_default_keyboard_layout() -> str:
    """Get default keyboard layout."""
    return load_branding().get("defaults", {}).get("keyboard_layout", "us")


def get_default_mode() -> str:
    """Get default desktop mode."""
    return load_branding().get("defaults", {}).get("mode", "light")


def get_default_accent() -> str:
    """Get default accent color."""
    return load_branding().get("defaults", {}).get("accent", "blue")


def get_default_panel_position() -> str:
    """Get default panel position."""
    return load_branding().get("defaults", {}).get("panel_position", "bottom")


def get_default_panel_alignment() -> str:
    """Get default panel alignment."""
    return load_branding().get("defaults", {}).get("panel_alignment", "center")


def get_default_compositor() -> str:
    """Get default compositor."""
    return load_branding().get("defaults", {}).get("compositor", "picom")


def get_default_wallpaper_light() -> str:
    """Get default light wallpaper ID."""
    return load_branding().get("defaults", {}).get("wallpaper_light", "morning-current")


def get_default_wallpaper_dark() -> str:
    """Get default dark wallpaper ID."""
    return load_branding().get("defaults", {}).get("wallpaper_dark", "night-current")


def get_iso_application() -> str:
    """Get ISO application string."""
    return load_branding().get("iso", {}).get("application", "Aaykra 1.0 Aurora")


def get_iso_preparer() -> str:
    """Get ISO preparer string."""
    return load_branding().get("iso", {}).get("preparer", "Aaykra Project")


def get_iso_publisher() -> str:
    """Get ISO publisher string."""
    return load_branding().get("iso", {}).get("publisher", "Aaykra Project")


def get_iso_volume() -> str:
    """Get ISO volume label."""
    return load_branding().get("iso", {}).get("volume", "AAYKRA_1_0_AMD64")


def get_logo_path(key: str) -> str:
    """Get logo path by key (mark, mark_mono, wordmark, lockup)."""
    logos = load_branding().get("logo", {})
    return logos.get(key, "")


# Backwards-compatible direct access
branding = load_branding()