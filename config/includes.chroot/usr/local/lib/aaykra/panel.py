"""
Panel layout management: copy layout XML, write xfconf, restart panel.
"""
import shutil
from pathlib import Path
from typing import Dict, Optional

from .common import LOG, get_xfconf, set_xfconf, restart_xfce_panel

LAYOUT_DIR = Path("/usr/share/aaykra/panel-layouts")
VALID_LAYOUTS = {
    "bottom-center": "bottom-center.xml",
    "bottom-left": "bottom-left.xml",
    "top-center": "top-center.xml",
    "top-left": "top-left.xml",
}


def get_available_layouts() -> Dict[str, str]:
    """Return mapping of layout names to XML filenames."""
    return VALID_LAYOUTS.copy()


def get_current_layout() -> str:
    """Get current panel layout from xfconf."""
    position = get_xfconf("xfce4-panel", "/panels/panel-1/position") or "p=6"
    # Parse position: p=6 is bottom, p=8 is top
    # x coordinate determines left/center
    if "p=8" in position:
        align = "left" if "x=0" in position else "center"
        return f"top-{align}"
    else:
        align = "left" if "x=0" in position else "center"
        return f"bottom-{align}"


def apply_layout(layout_name: str) -> bool:
    """Apply a panel layout by name."""
    if layout_name not in VALID_LAYOUTS:
        LOG.error("Invalid layout: %s", layout_name)
        return False

    xml_file = LAYOUT_DIR / VALID_LAYOUTS[layout_name]
    if not xml_file.exists():
        LOG.error("Layout XML not found: %s", xml_file)
        return False

    # Copy XML to xfconf location
    target = Path("/etc/xdg/xfce4/panel/default.xml")
    try:
        target.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(xml_file, target)
    except OSError as exc:
        LOG.error("Failed to copy panel layout: %s", exc)
        return False

    # Update aaykra channel
    position_map = {
        "bottom-center": ("bottom", "center"),
        "bottom-left": ("bottom", "left"),
        "top-center": ("top", "center"),
        "top-left": ("top", "left"),
    }
    position, alignment = position_map.get(layout_name, ("bottom", "center"))

    ok = True
    ok &= set_xfconf("aaykra", "aaykra/panel", layout_name)
    ok &= set_xfconf("aaykra", "aaykra/panel-position", position)
    ok &= set_xfconf("aaykra", "aaykra/panel-alignment", alignment)

    if ok:
        LOG.info("Applied panel layout: %s", layout_name)
        restart_xfce_panel()

    return ok


def get_layout_display_name(layout_name: str) -> str:
    """Get user-friendly display name for layout."""
    names = {
        "bottom-center": "Bottom Center (default)",
        "bottom-left": "Bottom Left (Windows 10 style)",
        "top-center": "Top Center",
        "top-left": "Top Left (classic)",
    }
    return names.get(layout_name, layout_name)