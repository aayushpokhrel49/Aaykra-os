#!/bin/bash
# Static repository validation. This script never builds an ISO and never
# requires root. It is called by test.sh and by the GitHub Actions static job.

set -Eeuo pipefail

REPO_ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
cd "${REPO_ROOT}" || exit 1

ERRORS=0
WARNINGS=0

error() {
    printf 'E: %s\n' "$*" >&2
    ERRORS=$((ERRORS + 1))
}

warn() {
    printf 'W: %s\n' "$*" >&2
    WARNINGS=$((WARNINGS + 1))
}

note() {
    printf '  %s\n' "$*"
}

require_file() {
    if [[ ! -f "$1" ]]; then
        error "missing required file: $1"
    fi
}

require_executable() {
    if [[ ! -x "$1" ]]; then
        error "not executable: $1"
    fi
}

REQUIRED_FILES=(
    .editorconfig
    .gitattributes
    .gitignore
    .shellcheckrc
    LICENSE
    build.sh
    test.sh
    config/README.md
    config/branding.conf
    config/auto/config
    config/auto/clean
    config/archives/README.md
    .github/dependabot.yml
    .github/workflows/build-iso.yml
    scripts/ci-build.sh
    scripts/collect-manifest.sh
    scripts/install-build-deps.sh
    scripts/make-release-parts.sh
    scripts/reassemble-iso.sh
    scripts/render-assets.sh
    scripts/render-branding.py
    scripts/validate.sh
    scripts/verify-packages.sh
    scripts/verify-reproducibility.sh
)
for file in "${REQUIRED_FILES[@]}"; do
    require_file "${file}"
done

for file in build.sh test.sh config/auto/config config/auto/clean; do
    require_executable "${file}"
done
for file in scripts/*.sh scripts/render-branding.py; do
    require_executable "${file}"
done

# Shell syntax. Include hooks when later stages add them.
mapfile -d '' SHELL_FILES < <(
    find . \
        \( -path ./.git -o -path ./build -o -path ./out \) -prune -o \
        -type f \
        \( -name '*.sh' -o -path './config/auto/config' -o -path './config/auto/clean' \
            -o -name '*.hook.chroot' -o -name '*.hook.binary' \) \
        -print0 | sort -z
)
if ((${#SHELL_FILES[@]} == 0)); then
    error "no shell files found"
else
    for file in "${SHELL_FILES[@]}"; do
        if ! bash -n "${file}"; then
            error "shell syntax: ${file}"
        fi
    done
    note "shell syntax: ${#SHELL_FILES[@]} files"
fi

if command -v shellcheck >/dev/null 2>&1; then
    if ! shellcheck -x -P SCRIPTDIR "${SHELL_FILES[@]}"; then
        error "shellcheck reported findings"
    else
        note "shellcheck: clean"
    fi
else
    warn "shellcheck not installed; syntax checked without lint"
fi

# Python syntax without creating bytecode files.
if ! python3 - <<'PY'
import ast
import pathlib
import sys

root = pathlib.Path(".")
failed = False
count = 0
for path in sorted(root.rglob("*.py")):
    if any(part in {".git", "build", "out", "__pycache__"} for part in path.parts):
        continue
    count += 1
    try:
        ast.parse(path.read_text(encoding="utf-8"), filename=str(path))
    except Exception as exc:
        print(f"E: Python syntax: {path}: {exc}", file=sys.stderr)
        failed = True
if count == 0:
    print("E: no Python files found", file=sys.stderr)
    failed = True
if failed:
    raise SystemExit(1)
print(f"  Python syntax: {count} files")
PY
then
    error "Python syntax validation failed"
fi

# JSON syntax, and strict UTF-8 for all text-like source files.
if ! python3 - <<'PY'
import json
import pathlib
import sys

root = pathlib.Path(".")
failed = False
json_count = 0
crlf_count = 0
skip = {".git", "build", "out", "__pycache__"}
for path in sorted(root.rglob("*")):
    if not path.is_file() or path.is_symlink():
        continue
    if any(part in skip for part in path.parts):
        continue
    data = path.read_bytes()
    if b"\x00" in data:
        continue
    if b"\r\n" in data:
        print(f"E: CRLF line ending: {path}", file=sys.stderr)
        crlf_count += 1
    if path.suffix == ".json":
        json_count += 1
        try:
            json.loads(data.decode("utf-8"))
        except Exception as exc:
            print(f"E: JSON: {path}: {exc}", file=sys.stderr)
            failed = True
if crlf_count:
    failed = True
if failed:
    raise SystemExit(1)
print(f"  JSON/UTF-8/LF: {json_count} JSON files, no CRLF")
PY
then
    error "JSON or line-ending validation failed"
fi

# YAML is mandatory in CI (python3-yaml is installed) and optional locally.
if python3 -c 'import yaml' >/dev/null 2>&1; then
    if ! python3 - <<'PY'
import pathlib
import sys
import yaml

root = pathlib.Path(".")
skip = {".git", "build", "out", "__pycache__"}
failed = False
count = 0
for path in sorted(root.rglob("*")):
    if path.suffix not in {".yml", ".yaml"} or not path.is_file():
        continue
    if any(part in skip for part in path.parts):
        continue
    count += 1
    try:
        with path.open(encoding="utf-8") as handle:
            list(yaml.safe_load_all(handle))
    except Exception as exc:
        print(f"E: YAML: {path}: {exc}", file=sys.stderr)
        failed = True
if count == 0:
    print("W: no YAML files found", file=sys.stderr)
if failed:
    raise SystemExit(1)
print(f"  YAML: {count} files")
PY
    then
        error "YAML validation failed"
    fi
else
    warn "PyYAML not installed; YAML validation skipped"
fi

# XML-family files, including SVG and GTK UI definitions.
if ! python3 - <<'PY'
import pathlib
import sys
import xml.etree.ElementTree as ET

root = pathlib.Path(".")
skip = {".git", "build", "out", "__pycache__"}
failed = False
count = 0
for path in sorted(root.rglob("*")):
    if path.suffix not in {".xml", ".svg", ".ui"} or not path.is_file():
        continue
    if any(part in skip for part in path.parts):
        continue
    count += 1
    try:
        ET.parse(path)
    except Exception as exc:
        print(f"E: XML: {path}: {exc}", file=sys.stderr)
        failed = True
if failed:
    raise SystemExit(1)
print(f"  XML: {count} files")
PY
then
    error "XML validation failed"
fi

# QML files are text; this does not replace qmllint, but it catches broken
# delimiters, unterminated strings, and comment damage before a Qt build.
if ! python3 - <<'PY'
import pathlib
import sys

root = pathlib.Path(".")
skip = {".git", "build", "out", "__pycache__"}
failed = False
count = 0

for path in sorted(root.rglob("*.qml")):
    if not path.is_file() or any(part in skip for part in path.parts):
        continue
    count += 1
    text = path.read_text(encoding="utf-8")
    stack = []
    pairs = {")": "(", "]": "[", "}": "{"}
    i = 0
    quote = None
    escaped = False
    line_comment = False
    block_comment = False
    while i < len(text):
        char = text[i]
        nxt = text[i + 1] if i + 1 < len(text) else ""
        if line_comment:
            if char == "\n":
                line_comment = False
            i += 1
            continue
        if block_comment:
            if char == "*" and nxt == "/":
                block_comment = False
                i += 2
            else:
                i += 1
            continue
        if quote:
            if escaped:
                escaped = False
            elif char == "\\":
                escaped = True
            elif char == quote:
                quote = None
            i += 1
            continue
        if char == "/" and nxt == "/":
            line_comment = True
            i += 2
            continue
        if char == "/" and nxt == "*":
            block_comment = True
            i += 2
            continue
        if char in {"'", '"', "`"}:
            quote = char
            i += 1
            continue
        if char in "([{":
            stack.append(char)
        elif char in ")]}":
            if not stack or stack.pop() != pairs[char]:
                print(f"E: QML delimiter mismatch: {path}: offset {i}", file=sys.stderr)
                failed = True
                break
        i += 1
    if quote:
        print(f"E: QML unterminated string: {path}", file=sys.stderr)
        failed = True
    if block_comment:
        print(f"E: QML unterminated block comment: {path}", file=sys.stderr)
        failed = True
    if stack:
        print(f"E: QML unclosed delimiter in {path}: {''.join(stack)}", file=sys.stderr)
        failed = True
if failed:
    raise SystemExit(1)
print(f"  QML: {count} files")
PY
then
    error "QML validation failed"
fi

# Desktop entries when present.
mapfile -d '' DESKTOP_FILES < <(
    find . \
        \( -path ./.git -o -path ./build -o -path ./out \) -prune -o \
        -type f -name '*.desktop' -print0 | sort -z
)
if ((${#DESKTOP_FILES[@]} > 0)); then
    if command -v desktop-file-validate >/dev/null 2>&1; then
        for file in "${DESKTOP_FILES[@]}"; do
            if ! desktop-file-validate "${file}"; then
                error "desktop entry: ${file}"
            fi
        done
        note "desktop entries: ${#DESKTOP_FILES[@]} files"
    else
        warn "desktop-file-validate not installed; ${#DESKTOP_FILES[@]} entries skipped"
    fi
fi

# Branding configuration and token references.
if ! python3 scripts/render-branding.py --config config/branding.conf --root config --check; then
    error "branding validation failed"
fi

# Package-list format, expected membership, and duplicate detection.
if ! python3 - <<'PY'
import pathlib
import re
import sys

root = pathlib.Path("config/package-lists")
expected = {
    "00-base.list.chroot",
    "10-desktop.list.chroot",
    "20-connectivity.list.chroot",
    "30-audio.list.chroot",
    "40-apps.list.chroot",
    "50-look.list.chroot",
    "60-firmware.list.chroot",
    "70-hardware-power-printing.list.chroot",
    "80-installer-live.list.chroot",
}
actual = {path.name for path in root.glob("*.list.chroot")}
if actual != expected:
    missing = sorted(expected - actual)
    extra = sorted(actual - expected)
    if missing:
        print(f"E: missing package lists: {', '.join(missing)}", file=sys.stderr)
    if extra:
        print(f"E: unexpected package lists: {', '.join(extra)}", file=sys.stderr)
    raise SystemExit(1)

package_re = re.compile(r"[a-z0-9][a-z0-9+.-]*")
seen = {}
order = []
failed = False
for path in sorted(root.glob("*.list.chroot")):
    for number, raw in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
        line = raw.strip()
        if not line or line.startswith("#"):
            continue
        if line != raw or any(char.isspace() for char in line):
            print(f"E: {path}:{number}: package line has whitespace", file=sys.stderr)
            failed = True
            continue
        if not package_re.fullmatch(line):
            print(f"E: {path}:{number}: invalid package name {line!r}", file=sys.stderr)
            failed = True
            continue
        if line in seen:
            print(
                f"E: duplicate package {line}: {seen[line]} and {path.name}",
                file=sys.stderr,
            )
            failed = True
            continue
        seen[line] = path.name
        order.append(line)
if failed:
    raise SystemExit(1)
if not order:
    print("E: no packages in package lists", file=sys.stderr)
    raise SystemExit(1)
print(f"  package lists: {len(order)} packages, no duplicates")
PY
then
    error "package-list validation failed"
fi

# Repository policy checks that are visible without an apt index.
if find config/archives -mindepth 1 -maxdepth 1 -type f ! -name 'README.md' -print -quit | grep -q .; then
    error "config/archives must contain only README.md"
fi

if ! grep -Fq -- '--apt-recommends false' config/auto/config; then
    error "config/auto/config must set --apt-recommends false"
fi
if ! grep -Fq -- '--debian-installer false' config/auto/config; then
    error "config/auto/config must set --debian-installer false"
fi
if ! grep -Fq -- 'non-free-firmware' config/auto/config; then
    error "config/auto/config must enable non-free-firmware"
fi
if ! grep -Eq -- '--updates true|--volatile true' config/auto/config; then
    error "config/auto/config must enable stable updates"
fi

# build.sh is allowed exactly one bare `lb config` call so live-build executes
# auto/config. No flags may live outside config/auto/config.
if [[ "$(grep -cE '^[[:space:]]*lb config' build.sh)" -ne 1 ]] ||
    ! grep -Eq '^[[:space:]]*lb config[[:space:]]*$' build.sh; then
    error "build.sh must invoke bare lb config exactly once"
fi
for file in test.sh scripts/*.sh config/auto/clean; do
    if [[ "${file}" == "scripts/validate.sh" ]]; then
        continue
    fi
    if grep -Fq -- 'lb config' "${file}"; then
        error "lb config flags must live only in config/auto/config: ${file}"
    fi
done
if [[ -e config/auto/build ]]; then
    error "config/auto/build must not exist; build.sh owns the build flow"
fi
if ! grep -Fq -- 'lb clean noauto "$@"' config/auto/clean; then
    error "config/auto/clean must wrap lb clean noauto"
fi
# shellcheck disable=SC2016
if ! grep -Fq -- 'lb config "${LB_ARGS[@]}" "$@"' config/auto/config; then
    error "config/auto/config must end with the single lb config invocation"
fi
if grep -RInE -- '(^|[[:space:]])(testing|unstable|sid)([[:space:]]|$)' \
    config/package-lists config/auto/config >/dev/null 2>&1; then
    error "testing/unstable/sid must not appear in package lists or build options"
fi

# Licence baseline.
if ! grep -Fq -- 'GNU GENERAL PUBLIC LICENSE' LICENSE ||
    ! grep -Fq -- 'Version 3' LICENSE; then
    error "LICENSE must contain the GPL version 3 text"
fi
if [[ -d assets ]] && find assets -mindepth 1 -type f ! -name 'LICENSE' ! -name 'README.md' -print -quit | grep -q .; then
    if [[ ! -f assets/LICENSE ]]; then
        error "assets/LICENSE is required when original artwork is present"
    fi
fi

# Wallpaper manifest and generated JSON drift, once Stage 3 has added them.
if [[ -f assets/wallpapers/manifest.json ]]; then
    if ! scripts/render-assets.sh --check; then
        error "rendered asset or wallpaper JSON drift"
    fi
fi

# Stage 3 defaults and xfconf must agree. These files are absent in Stage 2.
DEFAULTS_JSON="config/includes.chroot/usr/share/aaykra/defaults.json"
AAYKRA_XML="config/includes.chroot/etc/skel/.config/xfce4/xfconf/xfce-perchannel-xml/aaykra.xml"
if [[ -f "${DEFAULTS_JSON}" || -f "${AAYKRA_XML}" ]]; then
    if [[ ! -f "${DEFAULTS_JSON}" || ! -f "${AAYKRA_XML}" ]]; then
        error "defaults.json and aaykra.xml must be added together"
    else
        if ! python3 - "${DEFAULTS_JSON}" "${AAYKRA_XML}" <<'PY'
import json
import sys
import xml.etree.ElementTree as ET

defaults_path, xml_path = sys.argv[1:3]
with open(defaults_path, encoding="utf-8") as handle:
    defaults = json.load(handle)

required_defaults = {
    "mode": "aaykra/mode",
    "accent": "aaykra/accent",
    "panel": "aaykra/panel",
    "compositor": "aaykra/compositor",
    "wallpaper_light": "aaykra/wallpaper-light",
    "wallpaper_dark": "aaykra/wallpaper-dark",
}
for key in required_defaults:
    if key not in defaults:
        print(f"E: {defaults_path}: missing {key}", file=sys.stderr)
        raise SystemExit(1)

properties = {}
for prop in ET.parse(xml_path).getroot().iter("property"):
    name = prop.get("name")
    if name:
        properties[name] = prop.get("value", "")
failed = False
for key, prop_name in required_defaults.items():
    if prop_name not in properties:
        print(f"E: {xml_path}: missing {prop_name}", file=sys.stderr)
        failed = True
    elif properties[prop_name] != str(defaults[key]):
        print(
            f"E: defaults drift: {key}={defaults[key]!r} but "
            f"{prop_name}={properties[prop_name]!r}",
            file=sys.stderr,
        )
        failed = True
if failed:
    raise SystemExit(1)
print("  defaults/xfconf: aligned")
PY
        then
            error "defaults.json and aaykra.xml drift"
        fi
    fi
fi

# No build artifacts or caches in the source tree.
while IFS= read -r -d '' path; do
    error "tracked build artifact: ${path}"
done < <(
    find . \
        \( -path ./.git -o -path ./build -o -path ./out \) -prune -o \
        -type f \( -name '*.iso' -o -name '*.part.*' -o -name '*.qcow2' -o -name '*.pyc' \) \
        -print0
)
while IFS= read -r -d '' path; do
    error "cache directory in source tree: ${path}"
done < <(
    find . \
        \( -path ./.git -o -path ./build -o -path ./out \) -prune -o \
        -type d -name '__pycache__' -print0
)

if ((ERRORS > 0)); then
    printf 'FAIL: %d error(s), %d warning(s)\n' "${ERRORS}" "${WARNINGS}" >&2
    exit 1
fi
printf 'OK: static validation passed with %d warning(s)\n' "${WARNINGS}"
