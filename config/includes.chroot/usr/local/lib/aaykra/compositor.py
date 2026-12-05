"""
Compositor management: picom+alttab preset and xfwm4-native fallback.
"""
import os
import subprocess
from pathlib import Path
from typing import Optional

from .common import LOG, get_xfconf, set_xfconf, run_command

PICOM_CONFIG = Path("/usr/share/aaykra/compositor/picom.conf")
AAYKRA_XFWM4_COMPOSITOR = Path("/usr/share/aaykra/compositor/xfwm4-compositor.conf")


def get_current_compositor() -> str:
    """Get current compositor setting."""
    return get_xfconf("aaykra", "aaykra/compositor") or "picom"


def set_compositor(compositor: str) -> bool:
    """Set active compositor preset."""
    if compositor not in ("picom", "xfwm4"):
        LOG.error("Invalid compositor: %s", compositor)
        return False

    ok = True
    ok &= set_xfconf("aaykra", "aaykra/compositor", compositor)

    if compositor == "picom":
        ok &= enable_picom()
        ok &= disable_xfwm4_compositor()
        ok &= start_alttab()
    else:
        ok &= disable_picom()
        ok &= enable_xfwm4_compositor()
        ok &= stop_alttab()

    return ok


def enable_picom() -> bool:
    """Start picom with Aaykra config."""
    try:
        # Kill any existing picom
        run_command(["pkill", "-x", "picom"], capture=True, check=False)
        # Start with our config
        subprocess.Popen(
            ["picom", "--config", str(PICOM_CONFIG), "--daemon"],
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
            start_new_session=True,
        )
        return True
    except Exception as exc:
        LOG.error("Failed to start picom: %s", exc)
        return False


def disable_picom() -> bool:
    """Stop picom."""
    try:
        run_command(["pkill", "-x", "picom"], capture=True, check=False)
        return True
    except Exception as exc:
        LOG.error("Failed to stop picom: %s", exc)
        return False


def enable_xfwm4_compositor() -> bool:
    """Enable xfwm4 built-in compositor."""
    try:
        run_command(
            ["xfconf-query", "-c", "xfwm4", "-p", "/general/compositor", "-t", "bool", "-s", "true"],
            capture=True,
            check=True,
        )
        # Enable shadows, etc.
        run_command(
            ["xfconf-query", "-c", "xfwm4", "-p", "/compositor/shadows", "-t", "bool", "-s", "true"],
            capture=True,
            check=True,
        )
        run_command(
            ["xfconf-query", "-c", "xfwm4", "-p", "/compositor/popups_shadow", "-t", "bool", "-s", "true"],
            capture=True,
            check=True,
        )
        return True
    except Exception as exc:
        LOG.error("Failed to enable xfwm4 compositor: %s", exc)
        return False


def disable_xfwm4_compositor() -> bool:
    """Disable xfwm4 built-in compositor."""
    try:
        run_command(
            ["xfconf-query", "-c", "xfwm4", "-p", "/general/compositor", "-t", "bool", "-s", "false"],
            capture=True,
            check=True,
        )
        return True
    except Exception as exc:
        LOG.error("Failed to disable xfwm4 compositor: %s", exc)
        return False


def start_alttab() -> bool:
    """Start alttab daemon for window previews."""
    try:
        # Kill any existing alttab
        run_command(["pkill", "-x", "alttab"], capture=True, check=False)
        # Start with our settings: 12px radius, 160ms fade, blue frame
        subprocess.Popen(
            [
                "alttab",
                "-d", "2",           # delay
                "-w", "0",           # width (0 = auto)
                "-h", "0",           # height (0 = auto)
                "-fg", "#ffffff",    # text color
                "-bg", "#1e293b",    # background color
                "-frame", "#3b82f6", # frame color (accent blue)
                "-t", "160",         # fade time ms
                "-r", "12",          # corner radius
                "-i", "0.15",        # icon size factor
                "--daemon",
            ],
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
            start_new_session=True,
        )
        return True
    except Exception as exc:
        LOG.error("Failed to start alttab: %s", exc)
        return False


def stop_alttab() -> bool:
    """Stop alttab daemon."""
    try:
        run_command(["pkill", "-x", "alttab"], capture=True, check=False)
        return True
    except Exception as exc:
        LOG.error("Failed to stop alttab: %s", exc)
        return False


def get_compositor_status() -> Dict[str, Any]:
    """Get status of both compositors and alttab."""
    return {
        "active": get_current_compositor(),
        "picom_running": is_process_running("picom"),
        "xfwm4_compositor": get_xfconf("xfwm4", "/general/compositor") == "true",
        "alttab_running": is_process_running("alttab"),
    }


def is_process_running(name: str) -> bool:
    """Check if a process is running."""
    try:
        result = run_command(["pgrep", "-x", name], capture=True, check=False)
        return result.returncode == 0
    except Exception:
        return False


def apply_compositor_on_login() -> bool:
    """Apply saved compositor setting on login."""
    compositor = get_current_compositor()
    return set_compositor(compositor)