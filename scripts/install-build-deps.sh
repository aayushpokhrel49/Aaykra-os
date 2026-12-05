#!/bin/bash
# Install the pinned build toolchain inside the Debian trixie CI container.
#
# The extra APT source below is official Debian and exists only in the build
# host. It makes non-free-firmware package names visible to apt-cache for
# verification. It is never copied into the ISO or installed system.

set -Eeuo pipefail

if [[ ${EUID} -ne 0 ]]; then
    printf 'E: install-build-deps.sh must run as root\n' >&2
    exit 1
fi

if [[ ! -r /etc/os-release ]]; then
    printf 'E: cannot read /etc/os-release\n' >&2
    exit 1
fi
# shellcheck source=/dev/null
. /etc/os-release
if [[ "${ID:-}" != "debian" ||
    ( "${VERSION_CODENAME:-}" != "trixie" && "${VERSION_ID:-}" != "13" ) ]]; then
    printf 'E: this script requires Debian 13 trixie; found %s\n' "${PRETTY_NAME:-unknown}" >&2
    exit 1
fi

export DEBIAN_FRONTEND=noninteractive
export LC_ALL=C.UTF-8

VERIFY_SOURCES="/etc/apt/sources.list.d/aaykra-verify.sources"

# Detect the keyring format used by the existing Debian source
EXISTING_SOURCE=$(find /etc/apt/sources.list.d -name '*.sources' -exec grep -l 'URIs: http://deb.debian.org/debian' {} \; 2>/dev/null | head -1)
if [[ -n "${EXISTING_SOURCE}" ]]; then
    KEYRING=$(grep 'Signed-By:' "${EXISTING_SOURCE}" | head -1 | sed 's/.*Signed-By: *//')
else
    KEYRING="/usr/share/keyrings/debian-archive-keyring.pgp"
fi

# Only add the additional components (contrib, non-free, non-free-firmware)
# The main component is already provided by the existing Debian source
cat >"${VERIFY_SOURCES}" <<EOF
# Build-host only. Official Debian trixie indexes used to verify package names.
# Adds contrib, non-free, non-free-firmware components.
# Main component is provided by the existing Debian source.
Types: deb
URIs: http://deb.debian.org/debian
Suites: trixie trixie-updates
Components: contrib non-free non-free-firmware
Signed-By: ${KEYRING}
EOF

apt-get update \
    -o Acquire::Retries=3 \
    -o Acquire::http::Timeout=30 \
    -o Acquire::https::Timeout=30

PACKAGES=(
    apt-utils
    bc
    bzip2
    ca-certificates
    cpio
    debootstrap
    desktop-file-utils
    dosfstools
    e2fsprogs
    fakeroot
    file
    findutils
    gdisk
    git
    gnupg
    grub-efi-amd64-bin
    grub-efi-amd64-signed
    grub-pc-bin
    gzip
    isolinux
    libxml2-utils
    live-build
    mtools
    parted
    procps
    python3
    python3-yaml
    rsync
    shellcheck
    shim-signed
    squashfs-tools
    syslinux
    syslinux-common
    syslinux-utils
    tar
    util-linux
    uuid-runtime
    wget
    xorriso
    xz-utils
    zstd
)

apt-get install -y --no-install-recommends "${PACKAGES[@]}"

DPKG_FORMAT="\${Package}\t\${Version}\n"
printf 'Build tool versions:\n'
dpkg-query -W -f="${DPKG_FORMAT}" \
    debootstrap live-build xorriso squashfs-tools syslinux grub-efi-amd64-signed \
    shim-signed python3 shellcheck | LC_ALL=C sort
