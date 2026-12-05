#!/bin/bash
# Aaykra ISO build entry point.
#
# This script must run inside Debian 13 (trixie) as root, normally in the
# privileged container started by scripts/ci-build.sh. It copies config/ to a
# disposable directory, renders branding tokens, runs live-build, enforces the
# ISO size ceiling, and publishes the final ISO under out/.

set -Eeuo pipefail

REPO_ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=config/branding.conf
. "${REPO_ROOT}/config/branding.conf"

umask 022
export LC_ALL=C.UTF-8
export TZ=UTC
export DEBIAN_FRONTEND=noninteractive

die() {
    printf 'E: %s\n' "$*" >&2
    exit 1
}

note() {
    printf '%s\n' "$*"
}

if [[ ${EUID} -ne 0 ]]; then
    die "build.sh must run as root inside a Debian trixie container"
fi

if [[ ! -r /etc/os-release ]]; then
    die "cannot read /etc/os-release; Debian trixie is required"
fi

# shellcheck source=/dev/null
. /etc/os-release
if [[ "${ID:-}" != "debian" ]]; then
    die "build.sh requires Debian; found ID=${ID:-unknown}. Use the trixie CI container."
fi
if [[ "${VERSION_CODENAME:-}" != "trixie" && "${VERSION_ID:-}" != "13" ]]; then
    die "build.sh requires Debian 13 trixie; found ${PRETTY_NAME:-unknown}"
fi

for command_name in lb python3; do
    command -v "${command_name}" >/dev/null 2>&1 ||
        die "missing required command: ${command_name}"
done

[[ "${AAYKRA_MAX_ISO_BYTES}" =~ ^[0-9]+$ ]] ||
    die "AAYKRA_MAX_ISO_BYTES is not an integer"
(( AAYKRA_MAX_ISO_BYTES > 0 )) ||
    die "AAYKRA_MAX_ISO_BYTES must be positive"

if [[ -z "${SOURCE_DATE_EPOCH:-}" ]]; then
    if SOURCE_DATE_EPOCH="$(git -C "${REPO_ROOT}" log -1 --format=%ct 2>/dev/null)" &&
        [[ -n "${SOURCE_DATE_EPOCH}" ]]; then
        :
    else
        SOURCE_DATE_EPOCH="$(date -u +%s)"
    fi
fi
[[ "${SOURCE_DATE_EPOCH}" =~ ^[0-9]+$ ]] ||
    die "SOURCE_DATE_EPOCH must be a Unix timestamp"
export SOURCE_DATE_EPOCH

BUILD_ROOT="${REPO_ROOT}/build"
WORK_DIR="${BUILD_ROOT}/live"
OUT_DIR="${REPO_ROOT}/out"
FINAL_ISO="${OUT_DIR}/${AAYKRA_ID}-${AAYKRA_VERSION}-${AAYKRA_ARCHITECTURE}.iso"

[[ ! -L "${BUILD_ROOT}" ]] || die "build/ must not be a symlink"
[[ ! -L "${WORK_DIR}" ]] || die "build/live must not be a symlink"
case "${WORK_DIR}" in
    "${REPO_ROOT}/build/live") ;;
    *) die "refusing to clean unexpected work directory: ${WORK_DIR}" ;;
esac

note "Aaykra ${AAYKRA_VERSION} ${AAYKRA_CODENAME} (${AAYKRA_ARCHITECTURE})"
note "source date: ${SOURCE_DATE_EPOCH}"
if [[ -n "${SNAPSHOT_DATE:-}" ]]; then
    note "Debian snapshot: ${SNAPSHOT_DATE}"
fi
DPKG_VERSION_FORMAT="\${Version}"
note "live-build: $(dpkg-query -W -f="${DPKG_VERSION_FORMAT}" live-build 2>/dev/null || printf 'unknown')"

mkdir -p "${BUILD_ROOT}" "${OUT_DIR}"
rm -rf -- "${WORK_DIR}"
mkdir -p "${WORK_DIR}/config"
cp -a "${REPO_ROOT}/config/." "${WORK_DIR}/config/"

chmod 0755 "${WORK_DIR}/config/auto/config" "${WORK_DIR}/config/auto/clean"
python3 "${REPO_ROOT}/scripts/render-branding.py" \
    --config "${REPO_ROOT}/config/branding.conf" \
    --root "${WORK_DIR}/config"

cd "${WORK_DIR}" || die "cannot enter build directory: ${WORK_DIR}"

# auto/clean runs the matching lb clean noauto; it only touches this disposable
# tree. The second command executes auto/config, the only source of lb flags.
lb clean --purge
lb config
lb build

mapfile -t ISO_CANDIDATES < <(
    find "${WORK_DIR}" -maxdepth 1 -type f -name '*.iso' -print | LC_ALL=C sort
)
if [[ ${#ISO_CANDIDATES[@]} -eq 0 ]]; then
    die "live-build finished without producing an ISO in ${WORK_DIR}"
fi
if [[ ${#ISO_CANDIDATES[@]} -ne 1 ]]; then
    printf 'E: expected one ISO, found:\n' >&2
    printf '  %s\n' "${ISO_CANDIDATES[@]}" >&2
    exit 1
fi

SOURCE_ISO="${ISO_CANDIDATES[0]}"
ISO_SIZE="$(stat -c '%s' "${SOURCE_ISO}")"
if (( ISO_SIZE >= AAYKRA_MAX_ISO_BYTES )); then
    printf 'E: ISO is %s bytes, which is not below the %s-byte ceiling\n' \
        "${ISO_SIZE}" "${AAYKRA_MAX_ISO_BYTES}" >&2
    printf 'E: inspect %s before trimming package groups\n' "${SOURCE_ISO}" >&2
    exit 1
fi

mv -f -- "${SOURCE_ISO}" "${FINAL_ISO}"
chmod 0644 "${FINAL_ISO}"

if command -v xorriso >/dev/null 2>&1; then
    xorriso -indev "${FINAL_ISO}" -pvd_info >/dev/null
fi

note "ISO: ${FINAL_ISO}"
note "size: ${ISO_SIZE} bytes ($((ISO_SIZE / 1024 / 1024)) MiB)"
note "ceiling: ${AAYKRA_MAX_ISO_BYTES} bytes"
note "build complete"
