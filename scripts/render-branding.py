#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""Validate branding.conf and expand @AAYKRA_*@ tokens in the build copy."""

from __future__ import annotations

import argparse
import re
import shlex
import sys
from pathlib import Path

TOKEN_RE = re.compile(r"@AAYKRA_[A-Z0-9_]+@")
KEY_RE = re.compile(r"^AAYKRA_[A-Z0-9_]+$")
REQUIRED_KEYS = {
    "AAYKRA_NAME",
    "AAYKRA_ID",
    "AAYKRA_VERSION",
    "AAYKRA_CODENAME",
    "AAYKRA_DISPLAY_NAME",
    "AAYKRA_DISTRIBUTOR",
    "AAYKRA_VENDOR",
    "AAYKRA_RELEASE_CHANNEL",
    "AAYKRA_DEBIAN_SUITE",
    "AAYKRA_DEBIAN_VERSION",
    "AAYKRA_ARCHITECTURE",
    "AAYKRA_DEBIAN_MIRROR",
    "AAYKRA_DEBIAN_SECURITY_MIRROR",
    "AAYKRA_HOMEPAGE",
    "AAYKRA_SUPPORT_URL",
    "AAYKRA_ISSUE_URL",
    "AAYKRA_SOURCE_URL",
    "AAYKRA_DOCUMENTATION_URL",
    "AAYKRA_GITHUB_REPOSITORY",
    "AAYKRA_LICENSE",
    "AAYKRA_ARTWORK_LICENSE",
    "AAYKRA_COPYRIGHT",
    "AAYKRA_LIVE_USER",
    "AAYKRA_LIVE_USER_FULLNAME",
    "AAYKRA_LIVE_HOSTNAME",
    "AAYKRA_DEFAULT_LOCALE",
    "AAYKRA_DEFAULT_KEYBOARD_MODEL",
    "AAYKRA_DEFAULT_KEYBOARD_LAYOUT",
    "AAYKRA_DEFAULT_TIMEZONE",
    "AAYKRA_ISO_APPLICATION",
    "AAYKRA_ISO_PUBLISHER",
    "AAYKRA_ISO_PREPARER",
    "AAYKRA_ISO_VOLUME",
    "AAYKRA_IMAGE_NAME",
    "AAYKRA_MAX_ISO_BYTES",
    "AAYKRA_TARGET_IDLE_RAM_MB",
    "AAYKRA_DEFAULT_MODE",
    "AAYKRA_DEFAULT_ACCENT",
    "AAYKRA_DEFAULT_PANEL",
    "AAYKRA_DEFAULT_COMPOSITOR",
    "AAYKRA_DEFAULT_WALLPAPER_LIGHT",
    "AAYKRA_DEFAULT_WALLPAPER_DARK",
    "AAYKRA_THEME_LIGHT",
    "AAYKRA_THEME_DARK",
    "AAYKRA_ICON_THEME",
    "AAYKRA_CURSOR_THEME",
    "AAYKRA_UI_FONT",
    "AAYKRA_MONO_FONT",
}
URL_KEYS = {
    "AAYKRA_HOMEPAGE",
    "AAYKRA_SUPPORT_URL",
    "AAYKRA_ISSUE_URL",
    "AAYKRA_SOURCE_URL",
    "AAYKRA_DOCUMENTATION_URL",
}


class BrandingError(Exception):
    """A user-facing branding validation error."""


def parse_branding(path: Path) -> dict[str, str]:
    if not path.is_file():
        raise BrandingError(f"branding file not found: {path}")
    values: dict[str, str] = {}
    for number, raw in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
        line = raw.strip()
        if not line or line.startswith("#"):
            continue
        try:
            parts = shlex.split(line, comments=True)
        except ValueError as exc:
            raise BrandingError(f"{path}:{number}: {exc}") from exc
        if len(parts) != 1 or "=" not in parts[0]:
            raise BrandingError(
                f"{path}:{number}: expected exactly one KEY=value assignment"
            )
        key, value = parts[0].split("=", 1)
        if not KEY_RE.fullmatch(key):
            raise BrandingError(f"{path}:{number}: invalid key {key!r}")
        if key in values:
            raise BrandingError(f"{path}:{number}: duplicate key {key}")
        if not value:
            raise BrandingError(f"{path}:{number}: empty value for {key}")
        if "\n" in value or "\r" in value:
            raise BrandingError(f"{path}:{number}: multiline value for {key}")
        values[key] = value

    missing = sorted(REQUIRED_KEYS - values.keys())
    if missing:
        raise BrandingError("missing required keys: " + ", ".join(missing))

    def check(pattern: str, keys: list[str], description: str) -> None:
        regex = re.compile(pattern)
        for key in keys:
            if not regex.fullmatch(values[key]):
                raise BrandingError(
                    f"{key}={values[key]!r} is not {description}"
                )

    check(r"[a-z][a-z0-9-]*", ["AAYKRA_ID"], "a lowercase identifier")
    check(r"[0-9]+(?:\.[0-9]+)*", ["AAYKRA_VERSION"], "a dotted numeric version")
    check(r"[A-Za-z][A-Za-z0-9]*", ["AAYKRA_CODENAME"], "an alphanumeric codename")
    check(r"[a-z0-9]+", ["AAYKRA_ARCHITECTURE"], "a lowercase architecture")
    check(r"[a-z][a-z0-9._-]*", ["AAYKRA_LIVE_USER"], "a UNIX user name")
    check(r"[a-zA-Z0-9][a-zA-Z0-9.-]*", ["AAYKRA_LIVE_HOSTNAME"], "a hostname")
    check(r"[A-Z0-9_]+", ["AAYKRA_ISO_VOLUME"], "an uppercase ISO volume label")
    check(r"[a-z0-9][a-z0-9.-]*", ["AAYKRA_IMAGE_NAME"], "a filename stem")
    check(r"[0-9]+", ["AAYKRA_MAX_ISO_BYTES", "AAYKRA_TARGET_IDLE_RAM_MB"], "an integer")
    check(r"[a-z][a-z0-9-]*", ["AAYKRA_DEFAULT_MODE"], "a mode identifier")
    check(r"[a-z][a-z0-9-]*", ["AAYKRA_DEFAULT_ACCENT"], "an accent identifier")
    check(r"[a-z][a-z0-9-]*", ["AAYKRA_DEFAULT_PANEL"], "a panel identifier")
    check(r"[a-z][a-z0-9-]*", ["AAYKRA_DEFAULT_COMPOSITOR"], "a compositor identifier")
    check(
        r"[a-z0-9][a-z0-9-]*",
        ["AAYKRA_DEFAULT_WALLPAPER_LIGHT", "AAYKRA_DEFAULT_WALLPAPER_DARK"],
        "a wallpaper identifier",
    )
    check(
        r"[A-Za-z0-9][A-Za-z0-9._-]*",
        ["AAYKRA_THEME_LIGHT", "AAYKRA_THEME_DARK"],
        "a theme identifier",
    )

    if len(values["AAYKRA_ISO_VOLUME"]) > 32:
        raise BrandingError("AAYKRA_ISO_VOLUME must be 32 characters or fewer")
    if int(values["AAYKRA_MAX_ISO_BYTES"]) <= 0:
        raise BrandingError("AAYKRA_MAX_ISO_BYTES must be positive")
    if int(values["AAYKRA_TARGET_IDLE_RAM_MB"]) <= 0:
        raise BrandingError("AAYKRA_TARGET_IDLE_RAM_MB must be positive")
    for key in URL_KEYS:
        if not values[key].startswith("https://"):
            raise BrandingError(f"{key} must be an https:// URL")
    if values["AAYKRA_DEFAULT_MODE"] not in {"light", "dark"}:
        raise BrandingError("AAYKRA_DEFAULT_MODE must be light or dark")
    if values["AAYKRA_DEFAULT_WALLPAPER_LIGHT"] == values[
        "AAYKRA_DEFAULT_WALLPAPER_DARK"
    ]:
        raise BrandingError("light and dark default wallpapers must differ")
    return values


def iter_text_files(root: Path):
    skip_dirs = {".git", "build", "out", "__pycache__"}
    for path in sorted(root.rglob("*")):
        if not path.is_file() or path.is_symlink():
            continue
        if any(part in skip_dirs for part in path.relative_to(root).parts):
            continue
        try:
            data = path.read_bytes()
        except OSError as exc:
            raise BrandingError(f"cannot read {path}: {exc}") from exc
        if b"\x00" in data:
            continue
        try:
            text = data.decode("utf-8")
        except UnicodeDecodeError:
            continue
        yield path, text


def expand(root: Path, values: dict[str, str]) -> tuple[int, int]:
    files_changed = 0
    replacements = 0
    unknown: set[str] = set()
    for path, text in iter_text_files(root):
        matches = TOKEN_RE.findall(text)
        if not matches:
            continue
        for token in matches:
            key = token[1:-1]
            if key not in values:
                unknown.add(token)
        if unknown:
            continue
        new_text = TOKEN_RE.sub(lambda match: values[match.group(0)[1:-1]], text)
        if new_text != text:
            path.write_text(new_text, encoding="utf-8", newline="\n")
            files_changed += 1
            replacements += len(matches)
    if unknown:
        raise BrandingError(
            "unknown branding tokens: " + ", ".join(sorted(unknown))
        )
    for path, text in iter_text_files(root):
        leftover = TOKEN_RE.findall(text)
        if leftover:
            raise BrandingError(
                f"unexpanded token(s) in {path}: " + ", ".join(sorted(set(leftover)))
            )
    return files_changed, replacements


def check_tokens(root: Path, values: dict[str, str]) -> tuple[int, int]:
    token_count = 0
    file_count = 0
    unknown: set[str] = set()
    for _path, text in iter_text_files(root):
        matches = TOKEN_RE.findall(text)
        if not matches:
            continue
        file_count += 1
        token_count += len(matches)
        for token in matches:
            if token[1:-1] not in values:
                unknown.add(token)
    if unknown:
        raise BrandingError(
            "unknown branding tokens: " + ", ".join(sorted(unknown))
        )
    return file_count, token_count


def main(argv: list[str]) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--config",
        type=Path,
        default=Path(__file__).resolve().parent.parent / "config/branding.conf",
        help="path to branding.conf",
    )
    parser.add_argument(
        "--root",
        type=Path,
        required=True,
        help="tree whose text files contain @AAYKRA_*@ tokens",
    )
    parser.add_argument(
        "--check",
        action="store_true",
        help="validate configuration and tokens without writing",
    )
    args = parser.parse_args(argv)

    try:
        values = parse_branding(args.config)
        root = args.root.resolve()
        if not root.is_dir():
            raise BrandingError(f"root is not a directory: {root}")
        if args.check:
            files, tokens = check_tokens(root, values)
            print(f"branding configuration valid; {files} tokenised files, {tokens} tokens")
        else:
            files, replacements = expand(root, values)
            print(f"branding rendered; {files} files, {replacements} replacements")
    except BrandingError as exc:
        print(f"E: {exc}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))
