"""
Flatpak/Flathub management: remote state, install/remove, progress parsing.
"""
import json
import subprocess
from pathlib import Path
from typing import Any, Dict, List, Optional

from .catalog import get_apps
from .common import LOG, run_command

FLATHUB_REPO = "flathub"
FLATHUB_URL = "https://dl.flathub.org/repo/flathub.flatpakrepo"
SYSTEM_REPO = Path("/usr/share/aaykra/flatpak/flathub.flatpakrepo")


def is_flathub_enabled() -> bool:
    """Check if Flathub remote is configured."""
    try:
        result = run_command(["flatpak", "remotes", "--columns=name"], capture=True, check=False)
        return FLATHUB_REPO in result.stdout
    except Exception:
        return False


def enable_flathub() -> bool:
    """Add Flathub remote if not present."""
    if is_flathub_enabled():
        return True

    try:
        if SYSTEM_REPO.exists():
            run_command(
                ["flatpak", "remote-add", "--if-not-exists", "--system", FLATHUB_REPO, str(SYSTEM_REPO)],
                capture=True,
                check=True,
            )
        else:
            run_command(
                ["flatpak", "remote-add", "--if-not-exists", "--system", FLATHUB_REPO, FLATHUB_URL],
                capture=True,
                check=True,
            )
        return True
    except Exception as exc:
        LOG.error("Failed to enable Flathub: %s", exc)
        return False


def get_installed_apps() -> List[Dict[str, Any]]:
    """Get list of installed Flatpak applications."""
    try:
        result = run_command(
            ["flatpak", "list", "--app", "--columns=name,application,version,origin,installation"],
            capture=True,
            check=False,
        )
        apps = []
        for line in result.stdout.strip().splitlines():
            if line:
                parts = line.split("\t")
                if len(parts) >= 4:
                    apps.append({
                        "name": parts[0],
                        "id": parts[1],
                        "version": parts[2],
                        "origin": parts[3],
                    })
        return apps
    except Exception as exc:
        LOG.error("Failed to list installed apps: %s", exc)
        return []


def is_app_installed(app_id: str) -> bool:
    """Check if a Flatpak app is installed."""
    try:
        result = run_command(["flatpak", "info", app_id], capture=True, check=False)
        return result.returncode == 0
    except Exception:
        return False


def install_app(app_id: str, progress_callback=None) -> bool:
    """Install a Flatpak application."""
    if not enable_flathub():
        return False

    try:
        cmd = ["flatpak", "install", "--system", "--noninteractive", "-y", FLATHUB_REPO, app_id]
        proc = subprocess.Popen(
            cmd,
            stdout=subprocess.PIPE,
            stderr=subprocess.STDOUT,
            text=True,
            bufsize=1,
        )

        for line in proc.stdout:
            if progress_callback:
                progress_callback(line.strip())

        proc.wait()
        return proc.returncode == 0
    except Exception as exc:
        LOG.error("Failed to install %s: %s", app_id, exc)
        return False


def remove_app(app_id: str) -> bool:
    """Remove a Flatpak application."""
    try:
        run_command(
            ["flatpak", "uninstall", "--system", "--noninteractive", "-y", app_id],
            capture=True,
            check=True,
        )
        # Clean up unused runtimes
        run_command(["flatpak", "uninstall", "--system", "--unused", "-y"], capture=True, check=False)
        return True
    except Exception as exc:
        LOG.error("Failed to remove %s: %s", app_id, exc)
        return False


def update_app(app_id: str, progress_callback=None) -> bool:
    """Update a specific Flatpak application."""
    try:
        cmd = ["flatpak", "update", "--system", "--noninteractive", "-y", app_id]
        proc = subprocess.Popen(
            cmd,
            stdout=subprocess.PIPE,
            stderr=subprocess.STDOUT,
            text=True,
            bufsize=1,
        )

        for line in proc.stdout:
            if progress_callback:
                progress_callback(line.strip())

        proc.wait()
        return proc.returncode == 0
    except Exception as exc:
        LOG.error("Failed to update %s: %s", app_id, exc)
        return False


def get_app_details(app_id: str) -> Optional[Dict[str, Any]]:
    """Get details for a Flatpak app from catalogue or flatpak."""
    # First check our catalogue
    apps = get_apps()
    for category in apps.get("categories", []):
        for cat_app in category.get("apps", []):
            # Our catalogue has app IDs directly
            if cat_app == app_id:
                return {"id": app_id, "category": category.get("name")}

    # Fallback to flatpak remote info
    try:
        result = run_command(
            ["flatpak", "remote-info", "--json", FLATHUB_REPO, app_id],
            capture=True,
            check=False,
        )
        if result.returncode == 0:
            return json.loads(result.stdout)
    except Exception:
        pass
    return None


def get_available_updates() -> List[Dict[str, Any]]:
    """Get list of available Flatpak updates."""
    try:
        result = run_command(
            ["flatpak", "update", "--system", "--noninteractive", "--dry-run"],
            capture=True,
            check=False,
        )
        updates = []
        # Parse output for update lines
        for line in result.stdout.splitlines():
            if "update" in line.lower():
                parts = line.split()
                if len(parts) >= 2:
                    updates.append({"id": parts[0], "version": parts[1] if len(parts) > 1 else ""})
        return updates
    except Exception as exc:
        LOG.error("Failed to check updates: %s", exc)
        return []


def get_catalogue_apps() -> List[Dict[str, Any]]:
    """Get all apps from our curated catalogue with metadata."""
    apps = get_apps()
    result = []
    for category in apps.get("categories", []):
        for app_id in category.get("apps", []):
            installed = is_app_installed(app_id)
            result.append({
                "id": app_id,
                "name": app_id.split(".")[-1].replace("_", " ").title(),
                "category": category.get("name"),
                "installed": installed,
            })
    return result