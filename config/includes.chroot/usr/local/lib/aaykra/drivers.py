"""
Hardware detection and driver install-plan generation.
No shell interpolation; uses apt CLI with structured output.
"""
import json
import subprocess
from pathlib import Path
from typing import Any, Dict, List, Optional

from .catalog import get_driver_categories
from .common import LOG, run_command


def detect_hardware() -> Dict[str, List[str]]:
    """Detect hardware requiring proprietary drivers."""
    detected = {"nvidia": [], "wifi": [], "bluetooth": [], "cpu": []}

    # NVIDIA GPU detection
    try:
        result = run_command(["lspci", "-nn"], capture=True, check=False)
        if result.returncode == 0:
            for line in result.stdout.splitlines():
                if "NVIDIA" in line and ("VGA" in line or "3D" in line or "Display" in line):
                    detected["nvidia"].append(line.strip())
    except Exception:
        pass

    # Wi-Fi hardware
    try:
        result = run_command(["lspci", "-nn"], capture=True, check=False)
        if result.returncode == 0:
            for line in result.stdout.splitlines():
                if any(kw in line for kw in ["Network", "Wireless", "WiFi", "802.11"]):
                    detected["wifi"].append(line.strip())
    except Exception:
        pass

    # Bluetooth
    try:
        result = run_command(["lsusb"], capture=True, check=False)
        if result.returncode == 0:
            for line in result.stdout.splitlines():
                if "Bluetooth" in line:
                    detected["bluetooth"].append(line.strip())
    except Exception:
        pass

    # CPU microcode
    try:
        result = run_command(["lscpu"], capture=True, check=False)
        if result.returncode == 0:
            for line in result.stdout.splitlines():
                if "Vendor ID" in line:
                    detected["cpu"].append(line.strip())
    except Exception:
        pass

    return detected


def get_driver_plan(hardware: Dict[str, List[str]]) -> List[Dict[str, Any]]:
    """Generate install plan based on detected hardware."""
    plan = []
    categories = get_driver_categories()

    for category in categories:
        cat_id = category.get("id")
        should_install = False

        if cat_id == "nvidia" and hardware.get("nvidia"):
            should_install = True
        elif cat_id == "nvidia-open" and hardware.get("nvidia"):
            # Could check GPU generation for open kernel module
            should_install = False  # Default to proprietary
        elif cat_id == "amd-firmware":
            should_install = True  # Always useful on AMD
        elif cat_id == "intel-firmware":
            should_install = True  # Always useful on Intel
        elif cat_id == "wifi-firmware" and hardware.get("wifi"):
            should_install = True
        elif cat_id == "microcode" and hardware.get("cpu"):
            should_install = True

        if should_install:
            plan.append({
                "id": cat_id,
                "name": category.get("name"),
                "description": category.get("description"),
                "packages": category.get("packages", []),
                "requires_reboot": category.get("requires_reboot", False),
                "kernel_module": category.get("kernel_module"),
            })

    return plan


def install_packages(packages: List[str], progress_callback=None) -> bool:
    """Install packages via apt with progress parsing."""
    if not packages:
        return True

    try:
        # Update package list first
        run_command(["apt-get", "update"], capture=True, check=True)

        # Install with progress
        cmd = ["apt-get", "install", "-y"] + packages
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
        LOG.error("Package installation failed: %s", exc)
        return False


def remove_packages(packages: List[str]) -> bool:
    """Remove packages via apt."""
    if not packages:
        return True

    try:
        cmd = ["apt-get", "remove", "--purge", "-y"] + packages
        run_command(cmd, capture=True, check=True)
        run_command(["apt-get", "autoremove", "-y"], capture=True, check=True)
        return True
    except Exception as exc:
        LOG.error("Package removal failed: %s", exc)
        return False


def get_installed_driver_packages() -> List[str]:
    """Get list of currently installed driver packages from allowlist."""
    categories = get_driver_categories()
    all_driver_packages = []
    for cat in categories:
        all_driver_packages.extend(cat.get("packages", []))

    installed = []
    for pkg in all_driver_packages:
        try:
            result = run_command(["dpkg-query", "-W", "-f=${Status}", pkg], capture=True, check=False)
            if "install ok installed" in result.stdout:
                installed.append(pkg)
        except Exception:
            pass
    return installed


def is_driver_installed(category_id: str) -> bool:
    """Check if a driver category is installed."""
    categories = get_driver_categories()
    for cat in categories:
        if cat.get("id") == category_id:
            packages = cat.get("packages", [])
            return all(is_package_installed(pkg) for pkg in packages)
    return False


def is_package_installed(package: str) -> bool:
    """Check if a package is installed."""
    try:
        result = run_command(["dpkg-query", "-W", "-f=${Status}", package], capture=True, check=False)
        return "install ok installed" in result.stdout
    except Exception:
        return False