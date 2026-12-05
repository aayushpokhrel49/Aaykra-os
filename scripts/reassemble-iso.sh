#!/bin/bash
# Reassemble a split Aaykra ISO release. This file is checked in and copied
# beside the split parts as <iso>.reassemble.sh; it has no repository
# dependencies and verifies SHA256SUMS when that file is present.

set -Eeuo pipefail

FORCE=0
ISO_NAME=""
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
SCRIPT_NAME="$(basename -- "${BASH_SOURCE[0]}")"

usage() {
    cat <<'EOF'
Usage: ./<name>.reassemble.sh [--force] [--name ISO_NAME]

If the script is named <name>.reassemble.sh, ISO_NAME defaults to <name>.
It reads <ISO_NAME>.part.aa, .part.ab, ... in the same directory, verifies
the SHA256 in SHA256SUMS when available, and writes ISO_NAME.
EOF
}

while (($# > 0)); do
    case "$1" in
        --force)
            FORCE=1
            shift
            ;;
        --name)
            [[ $# -ge 2 ]] || {
                usage >&2
                exit 2
            }
            ISO_NAME="$2"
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

if [[ -z "${ISO_NAME}" ]]; then
    case "${SCRIPT_NAME}" in
        *.reassemble.sh) ISO_NAME="${SCRIPT_NAME%.reassemble.sh}" ;;
        *)
            printf 'E: cannot infer ISO name; pass --name\n' >&2
            exit 2
            ;;
    esac
fi

if [[ -e "${SCRIPT_DIR}/${ISO_NAME}" && "${FORCE}" -ne 1 ]]; then
    printf 'E: target already exists: %s (use --force)\n' "${ISO_NAME}" >&2
    exit 1
fi

shopt -s nullglob
PARTS=("${SCRIPT_DIR}/${ISO_NAME}.part."*)
shopt -u nullglob
if ((${#PARTS[@]} == 0)); then
    printf 'E: no parts found for %s\n' "${ISO_NAME}" >&2
    exit 1
fi

mapfile -t PARTS < <(printf '%s\n' "${PARTS[@]}" | LC_ALL=C sort)
LETTERS=(a b c d e f g h i j k l m n o p q r s t u v w x y z)
for index in "${!PARTS[@]}"; do
    if ((index >= 26 * 26)); then
        printf 'E: too many parts\n' >&2
        exit 1
    fi
    expected="${LETTERS[index / 26]}${LETTERS[index % 26]}"
    part="${PARTS[index]}"
    suffix="${part##*.part.}"
    if [[ "${suffix}" != "${expected}" ]]; then
        printf 'E: missing or unordered part: expected .part.%s, found %s\n' \
            "${expected}" "${part##*/}" >&2
        exit 1
    fi
    if [[ ! -s "${part}" ]]; then
        printf 'E: empty part: %s\n' "${part##*/}" >&2
        exit 1
    fi
done

TARGET="${SCRIPT_DIR}/${ISO_NAME}"
TMP="${TARGET}.tmp.$$"
cleanup() {
    rm -f -- "${TMP}"
}
trap cleanup EXIT

verified_parts=0
whole_verified=0
has_sums=0
if [[ -f "${SCRIPT_DIR}/SHA256SUMS" ]]; then
    has_sums=1
    for part in "${PARTS[@]}"; do
        part_name="${part##*/}"
        # shellcheck disable=SC2016
        expected_hash="$(awk -v name="${part_name}" '
            $2 == name || $2 == "*" name { print $1; exit }
        ' "${SCRIPT_DIR}/SHA256SUMS")"
        if [[ -z "${expected_hash}" ]]; then
            printf 'W: no SHA-256 entry for %s\n' "${part_name}" >&2
            continue
        fi
        actual_hash="$(sha256sum -- "${part}" | awk '{print $1}')"
        if [[ "${actual_hash}" != "${expected_hash}" ]]; then
            printf 'E: SHA-256 mismatch for %s\n' "${part_name}" >&2
            printf '  expected %s\n' "${expected_hash}" >&2
            printf '  actual   %s\n' "${actual_hash}" >&2
            exit 1
        fi
        verified_parts=$((verified_parts + 1))
    done
    if ((verified_parts > 0)); then
        printf 'SHA-256 verified: %d part(s)\n' "${verified_parts}"
    fi
else
    printf 'W: SHA256SUMS not found; skipping part verification\n' >&2
fi

cat -- "${PARTS[@]}" >"${TMP}"

if ((has_sums == 1)); then
    # A whole-ISO entry is optional because releases ship split parts, but
    # verify it when a checksum file provides one.
    # shellcheck disable=SC2016
    expected_hash="$(awk -v name="${ISO_NAME}" '
        $2 == name || $2 == "*" name { print $1; exit }
    ' "${SCRIPT_DIR}/SHA256SUMS")"
    if [[ -n "${expected_hash}" ]]; then
        actual_hash="$(sha256sum -- "${TMP}" | awk '{print $1}')"
        if [[ "${actual_hash}" != "${expected_hash}" ]]; then
            printf 'E: SHA-256 mismatch for %s\n' "${ISO_NAME}" >&2
            printf '  expected %s\n' "${expected_hash}" >&2
            printf '  actual   %s\n' "${actual_hash}" >&2
            exit 1
        fi
        printf 'SHA-256 verified: %s\n' "${expected_hash}"
        whole_verified=1
    fi
fi
if ((verified_parts == 0)) && ((whole_verified == 0)) && ((has_sums == 1)); then
    printf 'W: no part checksums verified; compare the reassembled ISO manually\n' >&2
fi

mv -f -- "${TMP}" "${TARGET}"
chmod 0644 "${TARGET}"
printf 'reassembled: %s\n' "${TARGET}"
