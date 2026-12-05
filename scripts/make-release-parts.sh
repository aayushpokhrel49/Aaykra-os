#!/bin/bash
# Prepare release assets: either copy the ISO or split it into <2 GiB parts,
# copy the build metadata, and generate checksums for exactly those assets.
#
# The target directory must be empty. This keeps a tagged release reproducible
# and prevents stale parts from a previous build being uploaded.

set -Eeuo pipefail

REPO_ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=../config/branding.conf
. "${REPO_ROOT}/config/branding.conf"

export LC_ALL=C.UTF-8
umask 022

DEFAULT_CHUNK_BYTES=2000000000
GITHUB_ASSET_LIMIT=2147483648

usage() {
    cat <<'EOF'
Usage: scripts/make-release-parts.sh --iso ISO --out DIR [--chunk-bytes N]

  --iso ISO          ISO produced by build.sh.
  --out DIR          Empty directory to receive release assets.
  --chunk-bytes N    Split size; must be below GitHub's 2 GiB asset limit.
                     Defaults to 2,000,000,000 bytes.
EOF
}

ISO=""
OUT_DIR=""
CHUNK_BYTES="${DEFAULT_CHUNK_BYTES}"

while (($# > 0)); do
    case "$1" in
        --iso)
            [[ $# -ge 2 ]] || {
                usage >&2
                exit 2
            }
            ISO="$2"
            shift 2
            ;;
        --out)
            [[ $# -ge 2 ]] || {
                usage >&2
                exit 2
            }
            OUT_DIR="$2"
            shift 2
            ;;
        --chunk-bytes)
            [[ $# -ge 2 ]] || {
                usage >&2
                exit 2
            }
            CHUNK_BYTES="$2"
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

[[ -n "${ISO}" && -n "${OUT_DIR}" ]] || {
    usage >&2
    exit 2
}
[[ -f "${ISO}" ]] || {
    printf 'E: ISO not found: %s\n' "${ISO}" >&2
    exit 1
}
[[ "${CHUNK_BYTES}" =~ ^[0-9]+$ ]] || {
    printf 'E: --chunk-bytes must be an integer\n' >&2
    exit 2
}
(( CHUNK_BYTES > 0 )) || {
    printf 'E: --chunk-bytes must be positive\n' >&2
    exit 2
}
(( CHUNK_BYTES < GITHUB_ASSET_LIMIT )) || {
    printf 'E: --chunk-bytes must be below the GitHub 2 GiB limit (%s)\n' \
        "${GITHUB_ASSET_LIMIT}" >&2
    exit 2
}

ISO="$(realpath -- "${ISO}")"
OUT_DIR="$(realpath -m -- "${OUT_DIR}")"
ISO_DIR="$(dirname -- "${ISO}")"
ISO_NAME="$(basename -- "${ISO}")"

if [[ "${OUT_DIR}" == "/" || "${OUT_DIR}" == "${REPO_ROOT}" ]]; then
    printf 'E: refusing unsafe output directory: %s\n' "${OUT_DIR}" >&2
    exit 1
fi
if [[ -e "${OUT_DIR}" ]] && find "${OUT_DIR}" -mindepth 1 -maxdepth 1 -print -quit | grep -q .; then
    printf 'E: output directory is not empty: %s\n' "${OUT_DIR}" >&2
    exit 1
fi
mkdir -p "${OUT_DIR}"

for metadata in manifest.txt build-info.json; do
    [[ -f "${ISO_DIR}/${metadata}" ]] || {
        printf 'E: missing %s next to ISO; run collect-manifest.sh first\n' "${metadata}" >&2
        exit 1
    }
done

ISO_SIZE="$(stat -c '%s' "${ISO}")"
ASSETS=()

if (( ISO_SIZE <= CHUNK_BYTES )); then
    cp -p -- "${ISO}" "${OUT_DIR}/${ISO_NAME}"
    ASSETS+=("${ISO_NAME}")
else
    split \
        --bytes="${CHUNK_BYTES}" \
        --suffix-length=2 \
        --numeric-suffixes=0 \
        "${ISO}" "${OUT_DIR}/${ISO_NAME}.part.tmp"
    # Rename numeric suffixes 00.. into the documented alphabetic .part.aa form.
    LETTERS=(a b c d e f g h i j k l m n o p q r s t u v w x y z)
    for ((number = 0; number < 100; number++)); do
        old="$(printf '%s/%s.part.tmp%02d' "${OUT_DIR}" "${ISO_NAME}" "${number}")"
        [[ -e "${old}" ]] || continue
        letters="${LETTERS[number / 26]}${LETTERS[number % 26]}"
        new="${OUT_DIR}/${ISO_NAME}.part.${letters}"
        mv -- "${old}" "${new}"
        ASSETS+=("${ISO_NAME}.part.${letters}")
    done
    if ((${#ASSETS[@]} == 0)); then
        printf 'E: split produced no parts\n' >&2
        exit 1
    fi
    install -m 0755 \
        "${REPO_ROOT}/scripts/reassemble-iso.sh" \
        "${OUT_DIR}/${ISO_NAME}.reassemble.sh"
fi

for asset in "${ASSETS[@]}"; do
    if [[ ! -s "${OUT_DIR}/${asset}" ]]; then
        printf 'E: empty or missing release asset: %s\n' "${asset}" >&2
        exit 1
    fi
done

cp -p -- "${ISO_DIR}/manifest.txt" "${OUT_DIR}/manifest.txt"
cp -p -- "${ISO_DIR}/build-info.json" "${OUT_DIR}/build-info.json"

(
    cd "${OUT_DIR}" || exit 1
    sha256sum -- "${ASSETS[@]}" manifest.txt build-info.json >SHA256SUMS
    sha512sum -- "${ASSETS[@]}" manifest.txt build-info.json >SHA512SUMS
)

printf 'release assets in %s:\n' "${OUT_DIR}"
ls -lh "${OUT_DIR}"
