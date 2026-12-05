"""
Common utilities for Aaykra applications.
"""
import json
import logging
import os
import subprocess
import sys
from pathlib import Path
from typing import Any, Dict, List, Optional, Union

LOG = logging.getLogger("aaykra")

# XDG paths
XDG_CONFIG_HOME = Path(os.environ.get("XDG_CONFIG_HOME", Path.home() / ".config"))
XDG_DATA_HOME = Path(os.environ.get("XDG_DATA_HOME", Path.home() / ".local/share"))
XDG_CACHE_HOME = Path(os.environ.get("XDG_CACHE_HOME", Path.home() / ".cache"))

AAYKRA_CONFIG_DIR = XDG_CONFIG_HOME / "aaykra"
AAYKRA_DATA_DIR = XDG_DATA_HOME / "aaykra"
AAYKRA_CACHE_DIR = XDG_CACHE_HOME / "aaykra"

SYSTEM_BRANDING = Path("/usr/share/aaykra/branding.json")
SYSTEM_DEFAULTS = Path("/usr/share/aaykra/defaults.json")
SYSTEM_WALLPAPERS = Path("/usr/share/aaykra/wallpapers.json")
SYSTEM_APPS = Path("/usr/share/aaykra/apps.json")
SYSTEM_DRIVERS = Path("/usr/share/aaykra/drivers.json")
SYSTEM_CHEATSHEET = Path("/usr/share/aaykra/cheatsheet.json")
SYSTEM_TOKENS = Path("/usr/share/aaykra/theme/tokens.json")


def setup_logging(name: str = "aaykra", level: int = logging.INFO) -> logging.Logger:
    """Configure logging for Aaykra applications."""
    logger = logging.getLogger(name)
    logger.setLevel(level)
    if not logger.handlers:
        handler = logging.StreamHandler(sys.stderr)
        handler.setFormatter(logging.Formatter("%(name)s: %(levelname)s: %(message)s"))
        logger.addHandler(handler)
    return logger


def run_command(
    cmd: Union[str, List[str]],
    capture: bool = True,
    check: bool = True,
    env: Optional[Dict[str, str]] = None,
    cwd: Optional[Path] = None,
) -> subprocess.CompletedProcess:
    """Run a command with consistent error handling."""
    if isinstance(cmd, str):
        cmd = [cmd]
    LOG.debug("Running: %s", " ".join(cmd))
    try:
        result = subprocess.run(
            cmd,
            capture_output=capture,
            text=True,
            check=check,
            env=env,
            cwd=cwd,
        )
        return result
    except subprocess.CalledProcessError as exc:
        LOG.error("Command failed: %s", exc)
        if capture and exc.stderr:
            LOG.error("stderr: %s", exc.stderr)
        raise


def read_json(path: Path) -> Dict[str, Any]:
    """Read and parse JSON file."""
    try:
        with path.open("r", encoding="utf-8") as f:
            return json.load(f)
    except (OSError, json.JSONDecodeError) as exc:
        LOG.error("Failed to read %s: %s", path, exc)
        return {}


def write_json(path: Path, data: Dict[str, Any]) -> bool:
    """Write JSON file atomically."""
    try:
        path.parent.mkdir(parents=True, exist_ok=True)
        tmp = path.with_suffix(".tmp")
        with tmp.open("w", encoding="utf-8") as f:
            json.dump(data, f, indent=2)
            f.write("\n")
        tmp.replace(path)
        return True
    except OSError as exc:
        LOG.error("Failed to write %s: %s", path, exc)
        return False


def is_live_session() -> bool:
    """Detect if running in Aaykra live session."""
    return Path("/run/live/medium").exists() or os.environ.get("AAYKRA_LIVE") == "1"


def get_branding() -> Dict[str, Any]:
    """Load system branding configuration."""
    return read_json(SYSTEM_BRANDING)


def get_defaults() -> Dict[str, Any]:
    """Load system defaults."""
    return read_json(SYSTEM_DEFAULTS)


def get_user_config() -> Dict[str, Any]:
    """Load user-specific configuration."""
    path = AAYKRA_CONFIG_DIR / "user.json"
    if path.exists():
        return read_json(path)
    return {}


def save_user_config(data: Dict[str, Any]) -> bool:
    """Save user-specific configuration."""
    return write_json(AAYKRA_CONFIG_DIR / "user.json", data)


def get_xfconf(channel: str, property_name: str) -> Optional[str]:
    """Read a property from xfconf."""
    try:
        result = run_command(
            ["xfconf-query", "-c", channel, "-p", property_name], capture=True, check=False
        )
        if result.returncode == 0:
            return result.stdout.strip()
    except Exception:
        pass
    return None


def set_xfconf(channel: str, property_name: str, value: str, prop_type: str = "string") -> bool:
    """Write a property to xfconf."""
    try:
        run_command(
            ["xfconf-query", "-c", channel, "-p", property_name, "-t", prop_type, "-s", value],
            capture=True,
            check=True,
        )
        return True
    except Exception as exc:
        LOG.error("Failed to set xfconf %s/%s: %s", channel, property_name, exc)
        return False


def restart_xfce_panel() -> bool:
    """Restart xfce4-panel to apply changes."""
    try:
        run_command(["xfce4-panel", "-r"], capture=True, check=False)
        return True
    except Exception as exc:
        LOG.error("Failed to restart panel: %s", exc)
        return False


def get_desktop_mode() -> str:
    """Get current desktop mode (light/dark)."""
    # Check xfconf first
    mode = get_xfconf("xsettings", "/Net/ApplicationPreferDarkTheme")
    if mode is not None:
        return "dark" if mode == "true" else "light"
    # Fallback to GTK theme name
    theme = get_xfconf("xsettings", "/Net/ThemeName")
    if theme and "dark" in theme.lower():
        return "dark"
    return "light"


def set_desktop_mode(mode: str) -> bool:
    """Set desktop mode (light/dark)."""
    if mode not in ("light", "dark"):
        return False
    ok = True
    ok &= set_xfconf("xsettings", "/Net/ApplicationPreferDarkTheme", "true" if mode == "dark" else "false", "bool")
    ok &= set_xfconf("xsettings", "/Gtk/ApplicationPreferDarkTheme", "true" if mode == "dark" else "false", "bool")
    ok &= set_xfconf("aaykra", "aaykra/mode", mode)
    return ok


def get_desktop_accent() -> str:
    """Get current accent color name."""
    return get_xfconf("aaykra", "aaykra/accent") or "blue"


def set_desktop_accent(accent: str) -> bool:
    """Set accent color."""
    valid = {"blue", "purple", "pink", "green", "orange", "red"}
    if accent not in valid:
        return False
    ok = True
    ok &= set_xfconf("aaykra", "aaykra/accent", accent)
    # Update GTK theme via theme.py apply
    return ok