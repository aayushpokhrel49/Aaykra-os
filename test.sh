#!/bin/bash
# Aaykra test entry point.
#
# Default: run the static repository checks. The optional QEMU mode boots an
# already-built ISO through the Stage 8 harness; it does not download an image.

set -Eeuo pipefail

REPO_ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
MODE="static"
ISO=""

usage() {
    cat <<'EOF'
Usage: ./test.sh [--static | --qemu ISO]

  --static     Run shell, Python, JSON, YAML, XML, desktop, licensing,
               package-list, and branding checks. This is the default.
  --qemu ISO   Run the static checks, then boot ISO with tests/qemu/run-live.sh.
  -h, --help   Show this help.

The QEMU harness is part of Stage 8. Static checks never build an ISO and
never require root.
EOF
}

while (($# > 0)); do
    case "$1" in
        --static)
            MODE="static"
            shift
            ;;
        --qemu)
            [[ $# -ge 2 ]] || {
                printf 'E: --qemu requires an ISO path\n' >&2
                exit 2
            }
            MODE="qemu"
            ISO="$2"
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

"${REPO_ROOT}/scripts/validate.sh"

if [[ "${MODE}" == "static" ]]; then
    exit 0
fi

[[ -f "${ISO}" ]] || {
    printf 'E: ISO not found: %s\n' "${ISO}" >&2
    exit 1
}
[[ -s "${ISO}" ]] || {
    printf 'E: ISO is empty: %s\n' "${ISO}" >&2
    exit 1
}
ISO="$(cd -- "$(dirname -- "${ISO}")" && pwd)/$(basename -- "${ISO}")"

HARNESS="${REPO_ROOT}/tests/qemu/run-live.sh"
[[ -x "${HARNESS}" ]] || {
    printf 'E: QEMU harness not found or not executable: %s\n' "${HARNESS}" >&2
    exit 1
}

printf 'ISO: %s\n' "${ISO}"
printf 'size: %s bytes\n' "$(stat -c '%s' "${ISO}")"
exec "${HARNESS}" "${ISO}"
