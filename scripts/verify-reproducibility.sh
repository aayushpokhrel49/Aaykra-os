#!/bin/bash
# Compare two builds of the same source: package manifests, build metadata,
# and ISO checksums. A non-zero exit means the comparison needs attention.
#
# Exit codes:
#   0  identical inputs and outputs
#   1  not comparable (missing files, different commit/version/architecture)
#   2  comparable builds differ (apt drift, package set change, or ISO mismatch)

set -Eeuo pipefail

REPO_ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=../config/branding.conf
. "${REPO_ROOT}/config/branding.conf"

usage() {
    cat <<'EOF'
Usage: scripts/verify-reproducibility.sh BUILD_A BUILD_B

Each BUILD directory must contain manifest.txt and build-info.json from
scripts/collect-manifest.sh. The script prints package and ISO differences and
uses exit code 2 for comparable builds that differ.
EOF
}

if (($# == 1)) && [[ "$1" == "-h" || "$1" == "--help" ]]; then
    usage
    exit 0
fi
if (($# != 2)); then
    usage >&2
    exit 2
fi

A="$1"
B="$2"
for directory in "${A}" "${B}"; do
    for file in manifest.txt build-info.json; do
        if [[ ! -f "${directory}/${file}" ]]; then
            printf 'E: missing %s in %s\n' "${file}" "${directory}" >&2
            exit 1
        fi
    done
done

exec python3 - "${A}" "${B}" <<'PY'
import json
import pathlib
import sys

a_dir = pathlib.Path(sys.argv[1])
b_dir = pathlib.Path(sys.argv[2])


def load_info(directory: pathlib.Path) -> dict:
    return json.loads((directory / "build-info.json").read_text(encoding="utf-8"))


def load_manifest(directory: pathlib.Path) -> dict[str, str]:
    packages = {}
    for line in (directory / "manifest.txt").read_text(encoding="utf-8").splitlines():
        if not line:
            continue
        if ":" not in line:
            raise SystemExit(f"E: malformed manifest line in {directory}: {line!r}")
        package, version = line.split(":", 1)
        packages[package] = version
    return packages


try:
    a_info = load_info(a_dir)
    b_info = load_info(b_dir)
    a_manifest = load_manifest(a_dir)
    b_manifest = load_manifest(b_dir)
except (OSError, ValueError) as exc:
    print(f"E: {exc}", file=sys.stderr)
    raise SystemExit(1)

a_product = a_info.get("product", {})
b_product = b_info.get("product", {})
a_build = a_info.get("build", {})
b_build = b_info.get("build", {})

for key in ("name", "version", "architecture", "debian_suite"):
    if a_product.get(key) != b_product.get(key):
        print(
            f"E: product {key} differs: {a_product.get(key)!r} vs {b_product.get(key)!r}",
            file=sys.stderr,
        )
        raise SystemExit(1)

if a_build.get("commit") != b_build.get("commit"):
    print(
        "E: builds come from different commits: "
        f"{a_build.get('commit')} vs {b_build.get('commit')}",
        file=sys.stderr,
    )
    raise SystemExit(1)

comparable = True
if a_build.get("snapshot_date") != b_build.get("snapshot_date"):
    print(
        "W: snapshot pins differ: "
        f"{a_build.get('snapshot_date')} vs {b_build.get('snapshot_date')}"
    )
    comparable = False
if a_build.get("source_date_epoch") != b_build.get("source_date_epoch"):
    print(
        "W: source dates differ: "
        f"{a_build.get('source_date_epoch')} vs {b_build.get('source_date_epoch')}"
    )

added = sorted(b_manifest.keys() - a_manifest.keys())
removed = sorted(a_manifest.keys() - b_manifest.keys())
changed = sorted(
    package
    for package in a_manifest.keys() & b_manifest.keys()
    if a_manifest[package] != b_manifest[package]
)

print(f"manifest packages: {len(a_manifest)} vs {len(b_manifest)}")
if added:
    print(f"added ({len(added)}):")
    for package in added[:50]:
        print(f"  + {package} {b_manifest[package]}")
if removed:
    print(f"removed ({len(removed)}):")
    for package in removed[:50]:
        print(f"  - {package} {a_manifest[package]}")
if changed:
    print(f"version changes ({len(changed)}):")
    for package in changed[:50]:
        print(f"  ~ {package}: {a_manifest[package]} -> {b_manifest[package]}")

a_iso = a_info.get("iso", {})
b_iso = b_info.get("iso", {})
same_iso = a_iso.get("sha256") == b_iso.get("sha256")
if same_iso:
    print(f"ISO: identical ({a_iso.get('sha256')})")
else:
    print(f"ISO: differs ({a_iso.get('sha256')} vs {b_iso.get('sha256')})")

if not comparable:
    print("not comparable: snapshot pins differ")
    raise SystemExit(1)

if not added and not removed and not changed and same_iso:
    print("reproducible: manifests and ISO checksum are identical")
    raise SystemExit(0)

print("drift: comparable builds differ")
raise SystemExit(2)
PY
