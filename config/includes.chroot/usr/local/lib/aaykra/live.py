"""
Live session detection and install-boot flag management.
"""
import os
from pathlib import Path
from typing import Optional

from .common import LOG

LIVE_MEDIUM_PATH = Path("/run/live/medium")
INSTALL_BOOT_FLAG = Path("/run/live/install-boot")


def is_live_session() -> bool:
    """Detect if running in Aaykra live session."""
    return LIVE_MEDIUM_PATH.exists() or os.environ.get("AAYKRA_LIVE") == "1"


def is_install_boot() -> bool:
    """Check if this is the post-install first boot (install-boot flag)."""
    return INSTALL_BOOT_FLAG.exists()


def set_install_boot() -> bool:
    """Set the install-boot flag (called by Calamares after install)."""
    try:
        INSTALL_BOOT_FLAG.parent.mkdir(parents=True, exist_ok=True)
        INSTALL_BOOT_FLAG.write_text("1\n", encoding="utf-8")
        return True
    except OSError as exc:
        LOG.error("Failed to set install-boot flag: %s", exc)
        return False


def clear_install_boot() -> bool:
    """Clear the install-boot flag (called after first-boot setup)."""
    try:
        if INSTALL_BOOT_FLAG.exists():
            INSTALL_BOOT_FLAG.unlink()
        return True
    except OSError as exc:
        LOG.error("Failed to clear install-boot flag: %s", exc)
        return False


def get_live_username() -> str:
    """Get live session username."""
    return os.environ.get("AAYKRA_LIVE_USER", "aaykra")


def get_live_user_fullname() -> str:
    """Get live session user full name."""
    return os.environ.get("AAYKRA_LIVE_USER_FULLNAME", "Aaykra")


def get_live_hostname() -> str:
    """Get live session hostname."""
    return os.environ.get("AAYKRA_LIVE_HOSTNAME", "aaykra")


def cleanup_live_artifacts() -> bool:
    """Remove live-only files after installation."""
    # This is called by aaykra-postinstall in the target
    removed = 0
    live_files = [
        Path("/etc/sudoers.d/90-aaykra-live"),
        Path("/etc/lightdm/lightdm.conf.d/60-aaykra-live.conf"),
        Path("/etc/xdg/autostart/aaykra-live-session.desktop"),
        Path("/usr/local/bin/aaykra-install"),
        Path("/usr/local/share/applications/aaykra-install.desktop"),
    ]
    for path in live_files:
        try:
            if path.exists():
                path.unlink()
                removed += 1
        except OSError as exc:
            LOG.warning("Failed to remove %s: %s", path, exc)
    return removed > 0