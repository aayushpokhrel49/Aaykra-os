"""
Common JSON loading for Aaykra catalogues: apps, drivers, cheatsheet, wallpapers.
"""
import json
from pathlib import Path
from typing import Any, Dict, List, Optional

from .common import LOG, SYSTEM_APPS, SYSTEM_DRIVERS, SYSTEM_CHEATSHEET, SYSTEM_WALLPAPERS

_APPS_CACHE: Optional[Dict[str, Any]] = None
_DRIVERS_CACHE: Optional[Dict[str, Any]] = None
_CHEATSHEET_CACHE: Optional[Dict[str, Any]] = None
_WALLPAPERS_CACHE: Optional[Dict[str, Any]] = None


def _load(path: Path) -> Dict[str, Any]:
    if not path.exists():
        LOG.warning("Catalogue not found: %s", path)
        return {}
    try:
        with path.open("r", encoding="utf-8") as f:
            return json.load(f)
    except (OSError, json.JSONDecodeError) as exc:
        LOG.error("Failed to load %s: %s", path, exc)
        return {}


def get_apps() -> Dict[str, Any]:
    """Load Flathub apps catalogue."""
    global _APPS_CACHE
    if _APPS_CACHE is None:
        _APPS_CACHE = _load(SYSTEM_APPS)
    return _APPS_CACHE


def get_drivers() -> Dict[str, Any]:
    """Load driver allowlist catalogue."""
    global _DRIVERS_CACHE
    if _DRIVERS_CACHE is None:
        _DRIVERS_CACHE = _load(SYSTEM_DRIVERS)
    return _DRIVERS_CACHE


def get_cheatsheet() -> Dict[str, Any]:
    """Load Windows-to-Aaykra cheat sheet."""
    global _CHEATSHEET_CACHE
    if _CHEATSHEET_CACHE is None:
        _CHEATSHEET_CACHE = _load(SYSTEM_CHEATSHEET)
    return _CHEATSHEET_CACHE


def get_wallpapers() -> Dict[str, Any]:
    """Load wallpaper manifest."""
    global _WALLPAPERS_CACHE
    if _WALLPAPERS_CACHE is None:
        _WALLPAPERS_CACHE = _load(SYSTEM_WALLPAPERS)
    return _WALLPAPERS_CACHE


def get_app_categories() -> List[Dict[str, Any]]:
    """Get app categories from catalogue."""
    return get_apps().get("categories", [])


def get_driver_categories() -> List[Dict[str, Any]]:
    """Get driver categories from catalogue."""
    return get_drivers().get("categories", [])


def get_shortcut_mappings() -> List[Dict[str, Any]]:
    """Get keyboard shortcut mappings from cheatsheet."""
    return get_cheatsheet().get("shortcuts", [])


def get_cheatsheet_notes() -> List[str]:
    """Get cheatsheet notes."""
    return get_cheatsheet().get("notes", [])


def get_wallpaper_list() -> List[Dict[str, Any]]:
    """Get wallpaper list from manifest."""
    data = get_wallpapers()
    return data.get("wallpapers", [])


def get_default_wallpapers() -> tuple[str, str]:
    """Get default light and dark wallpaper IDs."""
    data = get_wallpapers()
    return data.get("default_light", "morning-current"), data.get("default_dark", "night-current")


def find_wallpaper_by_id(wallpaper_id: str) -> Optional[Dict[str, Any]]:
    """Find wallpaper entry by ID."""
    for wp in get_wallpaper_list():
        if wp.get("id") == wallpaper_id:
            return wp
    return None


def get_paired_wallpaper(wallpaper_id: str) -> Optional[str]:
    """Get the paired wallpaper ID for a given wallpaper."""
    wp = find_wallpaper_by_id(wallpaper_id)
    if wp:
        return wp.get("pair")
    return None