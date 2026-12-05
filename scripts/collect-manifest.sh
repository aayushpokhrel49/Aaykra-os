#!/bin/bash
# Collect the built chroot's package manifest and produce reproducible build
# metadata plus checksums in out/. Run after build.sh, before release splitting.

set -Eeuo pipefail

REPO_ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
set -a
# shellcheck source=../config/branding.conf
. "${REPO_ROOT}/config/branding.conf"
set +a

export LC_ALL=C.UTF-8
export TZ=UTC
umask 022

usage() {
    cat <<'EOF'
Usage: scripts/collect-manifest.sh ISO [--out DIR] [--chroot DIR]

  ISO          Built Aaykra ISO, normally out/aaykra-1.0-amd64.iso.
  --out DIR    Directory for manifest.txt, build-info.json, and checksums.
               Defaults to out/ and must contain the ISO.
  --chroot DIR Built live-build chroot. Defaults to build/live/chroot.
EOF
}

ISO=""
OUT_DIR="${REPO_ROOT}/out"
CHROOT_DIR="${REPO_ROOT}/build/live/chroot"

if (($# == 0)); then
    usage >&2
    exit 2
fi
case "$1" in
    -h | --help)
        usage
        exit 0
        ;;
esac
ISO="$1"
shift
while (($# > 0)); do
    case "$1" in
        --out)
            [[ $# -ge 2 ]] || {
                usage >&2
                exit 2
            }
            OUT_DIR="$2"
            shift 2
            ;;
        --chroot)
            [[ $# -ge 2 ]] || {
                usage >&2
                exit 2
            }
            CHROOT_DIR="$2"
            shift 2
            ;;
        -h | --help)
            usage
            exit 0
            ;;
        *)
            printf 'E: unknown argument: %s\n' "$1" >&2
            usage >&2
            exit 2
            ;;
    esac
done

[[ -f "${ISO}" ]] || {
    printf 'E: ISO not found: %s\n' "${ISO}" >&2
    exit 1
}
[[ -d "${CHROOT_DIR}" ]] || {
    printf 'E: chroot not found: %s\n' "${CHROOT_DIR}" >&2
    exit 1
}
ISO="$(realpath -- "${ISO}")"
OUT_DIR="$(realpath -m -- "${OUT_DIR}")"
CHROOT_DIR="$(realpath -m -- "${CHROOT_DIR}")"
ISO_DIR="$(dirname -- "${ISO}")"
if [[ "${ISO_DIR}" != "${OUT_DIR}" ]]; then
    printf 'E: ISO must be directly inside --out (%s), found %s\n' \
        "${OUT_DIR}" "${ISO_DIR}" >&2
    exit 1
fi
mkdir -p "${OUT_DIR}"

MANIFEST="${OUT_DIR}/manifest.txt"
BUILD_INFO="${OUT_DIR}/build-info.json"
SHA256_FILE="${OUT_DIR}/SHA256SUMS"
SHA512_FILE="${OUT_DIR}/SHA512SUMS"
MANIFEST_TMP="${OUT_DIR}/.manifest.$$"
BUILD_INFO_TMP="${OUT_DIR}/.build-info.$$"
SHA256_TMP="${OUT_DIR}/.sha256.$$"
SHA512_TMP="${OUT_DIR}/.sha512.$$"

cleanup() {
    rm -f -- "${MANIFEST_TMP}" "${BUILD_INFO_TMP}" "${SHA256_TMP}" "${SHA512_TMP}"
}
trap cleanup EXIT

# Prefer dpkg-query inside the chroot when running as root. Fall back to a
# read-only parse of the dpkg status file, which also works after the build.
manifest_ok=0
DPKG_MANIFEST_FORMAT="\${Package}:\${Version}\n"
if [[ ${EUID} -eq 0 ]] && command -v chroot >/dev/null 2>&1; then
    if chroot "${CHROOT_DIR}" \
        dpkg-query -W -f="${DPKG_MANIFEST_FORMAT}" >"${MANIFEST_TMP}" 2>/dev/null &&
        [[ -s "${MANIFEST_TMP}" ]]; then
        manifest_ok=1
    fi
fi
if ((manifest_ok == 0)); then
    python3 - "${CHROOT_DIR}/var/lib/dpkg/status" >"${MANIFEST_TMP}" <<'PY'
import pathlib
import sys

status = pathlib.Path(sys.argv[1])
if not status.is_file():
    raise SystemExit(f"dpkg status file not found: {status}")
entries = []
for paragraph in status.read_text(encoding="utf-8", errors="replace").split("\n\n"):
    fields = {}
    for line in paragraph.splitlines():
        if not line or line[0] in {" ", "\t"} or ": " not in line:
            continue
        key, value = line.split(": ", 1)
        fields[key] = value
    if fields.get("Status") == "install ok installed":
        package = fields.get("Package")
        version = fields.get("Version")
        if package and version:
            entries.append(f"{package}:{version}")
for entry in sorted(set(entries)):
    print(entry)
PY
fi

LC_ALL=C sort -o "${MANIFEST_TMP}" "${MANIFEST_TMP}"
PACKAGE_COUNT="$(wc -l <"${MANIFEST_TMP}" | tr -d '[:space:]')"
if [[ "${PACKAGE_COUNT}" == "0" ]]; then
    printf 'E: package manifest is empty\n' >&2
    exit 1
fi
mv -f -- "${MANIFEST_TMP}" "${MANIFEST}"

COMMIT=""
if git -C "${REPO_ROOT}" rev-parse --verify HEAD >/dev/null 2>&1; then
    COMMIT="$(git -C "${REPO_ROOT}" rev-parse HEAD)"
fi
SHORT_COMMIT="${COMMIT:0:12}"
BRANCH=""
if [[ -n "${COMMIT}" ]]; then
    BRANCH="$(git -C "${REPO_ROOT}" rev-parse --abbrev-ref HEAD 2>/dev/null || true)"
    if [[ "${BRANCH}" == "HEAD" ]]; then
        BRANCH="${GITHUB_REF_NAME:-detached}"
    fi
fi
DIRTY="false"
if [[ -n "${COMMIT}" ]] &&
    [[ -n "$(git -C "${REPO_ROOT}" status --porcelain --untracked-files=normal 2>/dev/null)" ]]; then
    DIRTY="true"
fi
TAG=""
if [[ "${GITHUB_REF_TYPE:-}" == "tag" ]]; then
    TAG="${GITHUB_REF_NAME:-}"
elif [[ -n "${COMMIT}" ]]; then
    TAG="$(git -C "${REPO_ROOT}" describe --tags --exact-match HEAD 2>/dev/null || true)"
fi
if [[ -z "${SOURCE_DATE_EPOCH:-}" ]]; then
    if [[ -n "${COMMIT}" ]]; then
        SOURCE_DATE_EPOCH="$(git -C "${REPO_ROOT}" log -1 --format=%ct)"
    else
        SOURCE_DATE_EPOCH="$(date -u +%s)"
    fi
fi
SNAPSHOT_DATE="${SNAPSHOT_DATE:-${AAYKRA_SNAPSHOT_DATE:-}}"
BUILD_DATE="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
DPKG_VERSION_FORMAT="\${Version}"
LIVE_BUILD_VERSION="$(dpkg-query -W -f="${DPKG_VERSION_FORMAT}" live-build 2>/dev/null || true)"
DEBIAN_VERSION="$(cat "${CHROOT_DIR}/etc/debian_version" 2>/dev/null || true)"
KERNEL="$(find "${CHROOT_DIR}/boot" -maxdepth 1 -type f -name 'vmlinuz-*' -printf '%f\n' 2>/dev/null |
    LC_ALL=C sort | tail -n 1 || true)"
BUILD_IMAGE="${AAYKRA_BUILD_IMAGE:-debian:trixie}"
BUILD_IMAGE_DIGEST="${AAYKRA_BUILD_IMAGE_DIGEST:-}"

export AAYKRA_COMMIT="${COMMIT}"
export AAYKRA_SHORT_COMMIT="${SHORT_COMMIT}"
export AAYKRA_BRANCH="${BRANCH}"
export AAYKRA_TAG="${TAG}"
export AAYKRA_DIRTY="${DIRTY}"
export AAYKRA_BUILD_DATE="${BUILD_DATE}"
export AAYKRA_SOURCE_DATE_EPOCH="${SOURCE_DATE_EPOCH}"
export AAYKRA_SNAPSHOT_DATE="${SNAPSHOT_DATE}"
export AAYKRA_LIVE_BUILD_VERSION="${LIVE_BUILD_VERSION}"
export AAYKRA_BUILT_DEBIAN_VERSION="${DEBIAN_VERSION}"
export AAYKRA_KERNEL="${KERNEL}"
export AAYKRA_BUILD_IMAGE="${BUILD_IMAGE}"
export AAYKRA_BUILD_IMAGE_DIGEST="${BUILD_IMAGE_DIGEST}"

python3 - "${ISO}" "${MANIFEST}" "${BUILD_INFO_TMP}" <<'PY'
import hashlib
import json
import os
import pathlib
import sys
from datetime import datetime, timezone

iso = pathlib.Path(sys.argv[1])
manifest = pathlib.Path(sys.argv[2])
output = pathlib.Path(sys.argv[3])


def env(name: str, default: str = "") -> str:
    return os.environ.get(name, default)


def sha256(path: pathlib.Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as handle:
        for chunk in iter(lambda: handle.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def sha512(path: pathlib.Path) -> str:
    digest = hashlib.sha512()
    with path.open("rb") as handle:
        for chunk in iter(lambda: handle.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


epoch_raw = env("AAYKRA_SOURCE_DATE_EPOCH")
epoch = int(epoch_raw) if epoch_raw.isdigit() else None
source_date = (
    datetime.fromtimestamp(epoch, tz=timezone.utc)
    .replace(microsecond=0)
    .isoformat()
    .replace("+00:00", "Z")
    if epoch is not None
    else None
)
manifest_lines = [
    line for line in manifest.read_text(encoding="utf-8").splitlines() if line
]
snapshot = env("AAYKRA_SNAPSHOT_DATE") or None
commit = env("AAYKRA_COMMIT") or None

info = {
    "schema": 1,
    "product": {
        "name": env("AAYKRA_NAME"),
        "id": env("AAYKRA_ID"),
        "version": env("AAYKRA_VERSION"),
        "codename": env("AAYKRA_CODENAME"),
        "display_name": env("AAYKRA_DISPLAY_NAME"),
        "architecture": env("AAYKRA_ARCHITECTURE"),
        "debian_suite": env("AAYKRA_DEBIAN_SUITE"),
        "debian_version": env("AAYKRA_DEBIAN_VERSION"),
        "license": env("AAYKRA_LICENSE"),
        "artwork_license": env("AAYKRA_ARTWORK_LICENSE"),
        "homepage": env("AAYKRA_HOMEPAGE"),
    },
    "build": {
        "commit": commit,
        "short_commit": env("AAYKRA_SHORT_COMMIT") or None,
        "branch": env("AAYKRA_BRANCH") or None,
        "tag": env("AAYKRA_TAG") or None,
        "dirty": env("AAYKRA_DIRTY", "false") == "true",
        "build_date": env("AAYKRA_BUILD_DATE"),
        "source_date_epoch": epoch,
        "source_date": source_date,
        "snapshot_date": snapshot,
        "live_build_version": env("AAYKRA_LIVE_BUILD_VERSION") or None,
        "built_debian_version": env("AAYKRA_BUILT_DEBIAN_VERSION") or None,
        "kernel": env("AAYKRA_KERNEL") or None,
        "build_image": env("AAYKRA_BUILD_IMAGE"),
        "build_image_digest": env("AAYKRA_BUILD_IMAGE_DIGEST") or None,
    },
    "iso": {
        "name": iso.name,
        "size_bytes": iso.stat().st_size,
        "sha256": sha256(iso),
        "sha512": sha512(iso),
    },
    "manifest": {
        "name": manifest.name,
        "package_count": len(manifest_lines),
        "sha256": sha256(manifest),
    },
}
output.write_text(json.dumps(info, indent=2, sort_keys=True) + "\n", encoding="utf-8")
PY

mv -f -- "${BUILD_INFO_TMP}" "${BUILD_INFO}"

ISO_NAME="$(basename -- "${ISO}")"
(
    cd "${OUT_DIR}" || exit 1
    sha256sum -- "${ISO_NAME}" manifest.txt build-info.json >"${SHA256_TMP}"
    sha512sum -- "${ISO_NAME}" manifest.txt build-info.json >"${SHA512_TMP}"
)
mv -f -- "${SHA256_TMP}" "${SHA256_FILE}"
mv -f -- "${SHA512_TMP}" "${SHA512_FILE}"

printf 'manifest: %s packages -> %s\n' "${PACKAGE_COUNT}" "${MANIFEST}"
printf 'build info: %s\n' "${BUILD_INFO}"
printf 'checksums: %s, %s\n' "${SHA256_FILE}" "${SHA512_FILE}"
