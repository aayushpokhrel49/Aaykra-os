#!/bin/bash
# Privileged Debian trixie container entry point used by GitHub Actions.
#
# The caller mounts the repository at /work. This script installs the build
# toolchain, verifies package names, runs static validation, builds the ISO,
# and writes the package manifest, build-info.json, and checksums under out/.

set -Eeuo pipefail

REPO_ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
cd "${REPO_ROOT}" || exit 1

if [[ ${EUID} -ne 0 ]]; then
    printf 'E: ci-build.sh must run as root in the privileged container\n' >&2
    exit 1
fi

export DEBIAN_FRONTEND=noninteractive
export LC_ALL=C.UTF-8
export TZ=UTC
umask 022

# The workspace is commonly owned by the GitHub runner UID while this
# container runs as root.
git config --global --add safe.directory "${REPO_ROOT}"

if [[ -z "${SOURCE_DATE_EPOCH:-}" ]]; then
    if SOURCE_DATE_EPOCH="$(git -C "${REPO_ROOT}" log -1 --format=%ct 2>/dev/null)"; then
        export SOURCE_DATE_EPOCH
    else
        SOURCE_DATE_EPOCH="$(date -u +%s)"
        export SOURCE_DATE_EPOCH
    fi
fi

printf '== Installing build dependencies ==\n'
"${REPO_ROOT}/scripts/install-build-deps.sh"

printf '== Verifying package lists against Debian trixie ==\n'
"${REPO_ROOT}/scripts/verify-packages.sh"

printf '== Running static validation ==\n'
"${REPO_ROOT}/test.sh" --static

printf '== Building ISO ==\n'
"${REPO_ROOT}/build.sh"

mapfile -t ISOS < <(
    find "${REPO_ROOT}/out" -maxdepth 1 -type f -name '*.iso' -print | LC_ALL=C sort
)
if [[ ${#ISOS[@]} -ne 1 ]]; then
    printf 'E: expected one ISO under out/, found %d\n' "${#ISOS[@]}" >&2
    exit 1
fi
ISO="${ISOS[0]}"

printf '== Collecting manifest and checksums ==\n'
"${REPO_ROOT}/scripts/collect-manifest.sh" "${ISO}"

for required in manifest.txt build-info.json SHA256SUMS SHA512SUMS; do
    if [[ ! -s "${REPO_ROOT}/out/${required}" ]]; then
        printf 'E: missing build output: out/%s\n' "${required}" >&2
        exit 1
    fi
done

(
    cd "${REPO_ROOT}/out" || exit 1
    sha256sum -c SHA256SUMS
    sha512sum -c SHA512SUMS
)

printf '== Artifact summary ==\n'
ls -lh "${REPO_ROOT}/out"
sha256sum "${ISO}"
