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

# Remove any existing sources for deb.debian.org to avoid conflicts
find /etc/apt/sources.list.d -name '*.sources' -o -name '*.list' | while read -r f; do
    if grep -q 'deb.debian.org/debian' "$f" 2>/dev/null; then
        echo "Removing existing source: $f"
        rm -f "$f"
    fi
done

# Check which keyring files exist
echo "Checking keyring files:" >&2
find /usr/share/keyrings -name 'debian-archive-keyring*' -type f 2>&1 | head -20 >&2

# Detect which keyring file exists
if [[ -f /usr/share/keyrings/debian-archive-keyring.pgp ]]; then
    KEYRING="/usr/share/keyrings/debian-archive-keyring.pgp"
elif [[ -f /usr/share/keyrings/debian-archive-keyring.gpg ]]; then
    KEYRING="/usr/share/keyrings/debian-archive-keyring.gpg"
else
    KEYRING="/usr/share/keyrings/debian-archive-keyring.gpg"
fi

echo "Selected KEYRING: ${KEYRING}" >&2

cat >"${VERIFY_SOURCES}" <<EOF
# Build-host only. Official Debian trixie indexes with all components.
# Debian 13 (trixie) does not have a separate security repository.
Types: deb
URIs: http://deb.debian.org/debian
Suites: trixie trixie-updates
Components: main contrib non-free non-free-firmware
Signed-By: ${KEYRING}
EOF

echo "Created ${VERIFY_SOURCES} with KEYRING=${KEYRING}" >&2
cat "${VERIFY_SOURCES}" >&2

# Show all sources
echo "All sources after creation:" >&2
find /etc/apt/sources.list.d -name '*.sources' -type f -exec cat {} \; 2>/dev/null >&2 || true
find /etc/apt/sources.list.d -name '*.list' -type f -exec cat {} \; 2>/dev/null >&2 || true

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
