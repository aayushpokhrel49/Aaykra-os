#!/bin/bash
# Verify every package-list entry against the apt indexes of Debian trixie.
#
# This is a CI gate, not a runtime check. Run it inside the Debian trixie build
# container after scripts/install-build-deps.sh has enabled the official
# non-free and non-free-firmware components on the build host.

set -Eeuo pipefail

REPO_ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
PACKAGE_DIR="${REPO_ROOT}/config/package-lists"
# shellcheck source=../config/branding.conf
. "${REPO_ROOT}/config/branding.conf"

export LC_ALL=C

EXPECTED_LISTS=(
    00-base.list.chroot
    10-desktop.list.chroot
    20-connectivity.list.chroot
    30-audio.list.chroot
    40-apps.list.chroot
    50-look.list.chroot
    60-firmware.list.chroot
    70-hardware-power-printing.list.chroot
    80-installer-live.list.chroot
)

if [[ -r /etc/os-release ]]; then
    # shellcheck source=/dev/null
    . /etc/os-release
fi
if [[ "${ID:-}" != "debian" ]] ||
    [[ "${VERSION_CODENAME:-}" != "${AAYKRA_DEBIAN_SUITE}" && "${VERSION_ID:-}" != "13" ]]; then
    printf 'E: package verification requires Debian %s\n' "${AAYKRA_DEBIAN_SUITE}" >&2
    exit 1
fi

command -v apt-cache >/dev/null 2>&1 || {
    printf 'E: apt-cache is not installed\n' >&2
    exit 1
}
if ! apt-cache show apt >/dev/null 2>&1; then
    printf 'E: apt indexes are empty; run apt-get update first\n' >&2
    exit 1
fi

declare -A seen=()
packages=()
missing=()
duplicates=()

for list_name in "${EXPECTED_LISTS[@]}"; do
    list_path="${PACKAGE_DIR}/${list_name}"
    if [[ ! -f "${list_path}" ]]; then
        printf 'E: missing package list: %s\n' "${list_path}" >&2
        exit 1
    fi
    while IFS= read -r raw || [[ -n "${raw}" ]]; do
        line="${raw#"${raw%%[![:space:]]*}"}"
        line="${line%"${line##*[![:space:]]}"}"
        if [[ -z "${line}" || "${line:0:1}" == "#" ]]; then
            continue
        fi
        if [[ ! "${line}" =~ ^[a-z0-9][a-z0-9+.-]+$ ]]; then
            printf 'E: %s: invalid package line: %s\n' "${list_name}" "${raw}" >&2
            exit 1
        fi
        if [[ -n "${seen[${line}]:-}" ]]; then
            duplicates+=("${line} (${seen[${line}]}, ${list_name})")
            continue
        fi
        seen["${line}"]="${list_name}"
        packages+=("${line}")
    done <"${list_path}"
done

extra_lists=()
while IFS= read -r -d '' path; do
    name="$(basename "${path}")"
    printf '%s\n' "${EXPECTED_LISTS[@]}" | grep -Fxq -- "${name}" || extra_lists+=("${name}")
done < <(find "${PACKAGE_DIR}" -maxdepth 1 -type f -name '*.list.chroot' -print0)

if ((${#extra_lists[@]} > 0)); then
    printf 'E: unexpected package list(s): %s\n' "${extra_lists[*]}" >&2
    exit 1
fi
if ((${#duplicates[@]} > 0)); then
    printf 'E: duplicate package(s):\n' >&2
    printf '  %s\n' "${duplicates[@]}" >&2
    exit 1
fi
if ((${#packages[@]} == 0)); then
    printf 'E: no packages found in %s\n' "${PACKAGE_DIR}" >&2
    exit 1
fi

for package in "${packages[@]}"; do
    if ! apt-cache show "${package}" >/dev/null 2>&1; then
        missing+=("${package} (${seen[${package}]})")
    fi
done

if ((${#missing[@]} > 0)); then
    printf 'E: package(s) not found in Debian %s indexes:\n' "${AAYKRA_DEBIAN_SUITE}" >&2
    printf '  %s\n' "${missing[@]}" >&2
    exit 1
fi

printf 'OK: %d packages across %d lists resolve in Debian %s\n' \
    "${#packages[@]}" "${#EXPECTED_LISTS[@]}" "${AAYKRA_DEBIAN_SUITE}"
