#!/bin/bash
# Render the committed Aaykra raster assets from assets/ into config/.
#
# Maintainer tool only. It is deliberately not part of the ISO build: rendered
# files are reviewed and committed, so two ISO builds cannot differ because of
# a host renderer version. Requires rsvg-convert and ImageMagick (magick or
# convert) only in write mode.
#
# Usage:
#   scripts/render-assets.sh          render all derivatives and wallpapers.json
#   scripts/render-assets.sh --check  verify sources, generated files, and JSON

set -Eeuo pipefail

REPO_ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
set -a
# shellcheck source=../config/branding.conf
. "${REPO_ROOT}/config/branding.conf"
set +a

export LC_ALL=C.UTF-8
export TZ=UTC
umask 022

ASSETS="${REPO_ROOT}/assets"
CONFIG_DIR="${REPO_ROOT}/config"
INCLUDES="${CONFIG_DIR}/includes.chroot"
BINARY="${CONFIG_DIR}/includes.binary"
WALLPAPER_MANIFEST="${ASSETS}/wallpapers/manifest.json"
WALLPAPER_JSON="${INCLUDES}/usr/share/aaykra/wallpapers.json"
MODE="write"

usage() {
    cat <<'EOF'
Usage: scripts/render-assets.sh [--check]

Without arguments, render every committed PNG/JPEG derivative and generate
config/includes.chroot/usr/share/aaykra/wallpapers.json from
assets/wallpapers/manifest.json.

--check  Validate the manifest, sources, generated files, and the generated
         wallpaper JSON without writing anything. Requires python3 only.
EOF
}

while (($# > 0)); do
    case "$1" in
        --check)
            MODE="check"
            shift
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

fail() {
    printf 'E: %s\n' "$*" >&2
    exit 1
}

require_source() {
    [[ -s "$1" ]] || fail "missing or empty source asset: ${1#"${REPO_ROOT}"/}"
}

check_file() {
    local path="$1"
    if [[ ! -s "${path}" ]]; then
        printf 'E: missing or empty generated file: %s\n' "${path#"${REPO_ROOT}"/}" >&2
        CHECK_FAILED=1
    fi
}

render_png() {
    local source="$1" output="$2" width="$3" height="$4"
    mkdir -p -- "$(dirname -- "${output}")"
    rsvg-convert -w "${width}" -h "${height}" -o "${output}" "${source}"
}

render_jpeg() {
    local source="$1" output="$2" width="$3" height="$4" quality="$5"
    local intermediate="${TMP_DIR}/render-${RENDER_COUNT}.png"
    RENDER_COUNT=$((RENDER_COUNT + 1))
    mkdir -p -- "$(dirname -- "${output}")"
    rsvg-convert -w "${width}" -h "${height}" -o "${intermediate}" "${source}"
    "${MAGICK[@]}" "${intermediate}" -strip -interlace Plane -quality "${quality}" "${output}"
}

BRAND_SOURCES=(
    aaykra-mark.svg
    aaykra-mark-mono.svg
    aaykra-wordmark.svg
    aaykra-lockup.svg
)
APP_ICONS=(
    aaykra-start
    aaykra-welcome
    aaykra-install
    aaykra-quick-settings
    aaykra-control-panel
    aaykra-software
)
ICON_SIZES=(24 32 48 64 128 256)
BOOT_SOURCES=(
    grub-background.svg
    syslinux-splash.svg
    plymouth-mark.svg
    plymouth-spinner.svg
    calamares-background.svg
    slideshow/01-fast.svg
    slideshow/02-familiar.svg
    slideshow/03-yours.svg
)

for source in "${BRAND_SOURCES[@]}"; do
    require_source "${ASSETS}/brand/${source}"
done
for icon in "${APP_ICONS[@]}"; do
    require_source "${ASSETS}/brand/app-icons/${icon}.svg"
done
for source in "${BOOT_SOURCES[@]}"; do
    require_source "${ASSETS}/boot/${source}"
done
[[ -s "${WALLPAPER_MANIFEST}" ]] ||
    fail "missing wallpaper manifest: assets/wallpapers/manifest.json"

if [[ "${MODE}" == "check" ]]; then
    CHECK_FAILED=0
    CHECK_COUNT=0

    check_file "${INCLUDES}/usr/share/aaykra/brand/aaykra-mark.svg"
    check_file "${INCLUDES}/usr/share/aaykra/brand/aaykra-mark-mono.svg"
    check_file "${INCLUDES}/usr/share/aaykra/brand/aaykra-lockup.svg"
    check_file "${INCLUDES}/usr/share/aaykra/brand/aaykra-mark-96.png"
    check_file "${INCLUDES}/usr/share/aaykra/brand/aaykra-mark-256.png"
    check_file "${INCLUDES}/usr/share/aaykra/brand/aaykra-lockup-480x96.png"
    CHECK_COUNT=$((CHECK_COUNT + 6))

    for icon in "${APP_ICONS[@]}"; do
        check_file "${INCLUDES}/usr/share/icons/hicolor/scalable/apps/${icon}.svg"
        CHECK_COUNT=$((CHECK_COUNT + 1))
        for size in "${ICON_SIZES[@]}"; do
            check_file "${INCLUDES}/usr/share/icons/hicolor/${size}x${size}/apps/${icon}.png"
            CHECK_COUNT=$((CHECK_COUNT + 1))
        done
    done

    check_file "${CONFIG_DIR}/bootloaders/splash.svg"
    CHECK_COUNT=$((CHECK_COUNT + 1))
    for directory in \
        "${INCLUDES}/usr/share/grub/themes/aaykra" \
        "${BINARY}/boot/grub/themes/aaykra"; do
        check_file "${directory}/background.png"
        check_file "${directory}/logo.png"
        CHECK_COUNT=$((CHECK_COUNT + 2))
    done

    check_file "${INCLUDES}/usr/share/plymouth/themes/aaykra/logo.png"
    CHECK_COUNT=$((CHECK_COUNT + 1))
    for number in {00..23}; do
        check_file "${INCLUDES}/usr/share/plymouth/themes/aaykra/spinner-${number}.png"
        CHECK_COUNT=$((CHECK_COUNT + 1))
    done

    check_file "${INCLUDES}/etc/calamares/branding/aaykra/background.png"
    check_file "${INCLUDES}/etc/calamares/branding/aaykra/logo.png"
    check_file "${INCLUDES}/etc/calamares/branding/aaykra/welcome.png"
    for number in 01 02 03; do
        check_file "${INCLUDES}/etc/calamares/branding/aaykra/slide-${number}.jpg"
        CHECK_COUNT=$((CHECK_COUNT + 1))
    done
    CHECK_COUNT=$((CHECK_COUNT + 3))

    python3 - check "${WALLPAPER_MANIFEST}" "${REPO_ROOT}" \
        "${INCLUDES}" "${WALLPAPER_JSON}" /dev/null \
        "${AAYKRA_DEFAULT_WALLPAPER_LIGHT}" "${AAYKRA_DEFAULT_WALLPAPER_DARK}" <<'PY'
import json
import pathlib
import sys

mode, manifest_path, repo_root, includes, json_path, _tsv_path, default_light, default_dark = (
    sys.argv[1:9]
)
repo_root = pathlib.Path(repo_root)
includes = pathlib.Path(includes)
manifest_path = pathlib.Path(manifest_path)
json_path = pathlib.Path(json_path)

try:
    manifest = json.loads(manifest_path.read_text(encoding="utf-8"))
except (OSError, ValueError) as exc:
    raise SystemExit(f"E: wallpaper manifest: {exc}")

if manifest.get("schema") != 1:
    raise SystemExit("E: wallpaper manifest schema must be 1")
entries = manifest.get("wallpapers")
if not isinstance(entries, list) or not entries:
    raise SystemExit("E: wallpaper manifest must contain a non-empty wallpapers list")

ids = set()
runtime = []
for entry in entries:
    required = {"id", "name", "mode", "pair", "source", "installed", "thumbnail"}
    missing = required - set(entry)
    if missing:
        raise SystemExit(f"E: wallpaper entry missing {sorted(missing)}")
    wallpaper_id = entry["id"]
    if wallpaper_id in ids:
        raise SystemExit(f"E: duplicate wallpaper id: {wallpaper_id}")
    ids.add(wallpaper_id)
    if entry["mode"] not in {"light", "dark"}:
        raise SystemExit(f"E: wallpaper {wallpaper_id} has invalid mode")
    if not entry["name"]:
        raise SystemExit(f"E: wallpaper {wallpaper_id} has no name")
    source = (repo_root / entry["source"]).resolve()
    try:
        source.relative_to((repo_root / "assets").resolve())
    except ValueError:
        raise SystemExit(f"E: wallpaper source escapes assets/: {source}")
    if source.suffix.lower() != ".svg":
        raise SystemExit(f"E: wallpaper source must be SVG: {entry['source']}")
    if not source.is_file() or source.stat().st_size == 0:
        raise SystemExit(f"E: wallpaper source missing: {entry['source']}")
    installed = entry["installed"]
    thumbnail = entry["thumbnail"]
    if not installed.startswith("/usr/share/backgrounds/aaykra/") or not installed.endswith(".jpg"):
        raise SystemExit(f"E: invalid installed wallpaper path: {installed}")
    if not thumbnail.startswith("/usr/share/backgrounds/aaykra/thumbnails/") or not thumbnail.endswith(".jpg"):
        raise SystemExit(f"E: invalid wallpaper thumbnail path: {thumbnail}")
    runtime.append(
        {
            "id": wallpaper_id,
            "name": entry["name"],
            "mode": entry["mode"],
            "pair": entry["pair"],
            "path": installed,
            "thumbnail": thumbnail,
        }
    )

for entry in entries:
    if entry["pair"] not in ids:
        raise SystemExit(f"E: wallpaper {entry['id']} pairs with unknown {entry['pair']}")
    if entry["pair"] == entry["id"]:
        raise SystemExit(f"E: wallpaper {entry['id']} pairs with itself")
    pair = next(item for item in entries if item["id"] == entry["pair"])
    if pair["pair"] != entry["id"]:
        raise SystemExit(f"E: wallpaper pair is not reciprocal: {entry['id']}")
    if pair["mode"] == entry["mode"]:
        raise SystemExit(f"E: wallpaper pair must cross modes: {entry['id']}")

light = sum(1 for item in entries if item["mode"] == "light")
dark = len(entries) - light
if light != 3 or dark != 3:
    raise SystemExit(f"E: expected 3 light and 3 dark wallpapers, found {light}/{dark}")
for wallpaper_id, expected_mode in ((default_light, "light"), (default_dark, "dark")):
    matches = [item for item in entries if item["id"] == wallpaper_id]
    if not matches:
        raise SystemExit(f"E: default wallpaper id missing from manifest: {wallpaper_id}")
    if matches[0]["mode"] != expected_mode:
        raise SystemExit(f"E: default wallpaper {wallpaper_id} must be {expected_mode}")

expected = {"schema": 1, "wallpapers": runtime}
try:
    actual = json.loads(json_path.read_text(encoding="utf-8"))
except FileNotFoundError:
    raise SystemExit(f"E: missing generated wallpaper JSON: {json_path}")
except ValueError as exc:
    raise SystemExit(f"E: generated wallpaper JSON is invalid: {exc}")
if actual != expected:
    raise SystemExit("E: wallpapers.json is out of sync with assets/wallpapers/manifest.json")

missing_outputs = []
for entry in entries:
    for key in ("installed", "thumbnail"):
        output = includes / entry[key].lstrip("/")
        if not output.is_file() or output.stat().st_size == 0:
            missing_outputs.append(str(output))
if missing_outputs:
    raise SystemExit("E: missing wallpaper output:\n  " + "\n  ".join(missing_outputs))
print(f"  wallpapers: {light} light + {dark} dark, JSON and outputs in sync")
PY

    if ((CHECK_FAILED != 0)); then
        fail "generated assets are incomplete"
    fi
    printf 'OK: %d rendered assets present, no drift\n' "${CHECK_COUNT}"
    exit 0
fi

command -v rsvg-convert >/dev/null 2>&1 ||
    fail "rsvg-convert is required (librsvg2-bin)"
if command -v magick >/dev/null 2>&1; then
    MAGICK=(magick)
elif command -v convert >/dev/null 2>&1; then
    MAGICK=(convert)
else
    fail "ImageMagick (magick or convert) is required"
fi

TMP_DIR="$(mktemp -d)"
cleanup() {
    rm -rf -- "${TMP_DIR}"
}
trap cleanup EXIT
RENDER_COUNT=0

# Brand vectors and raster sizes.
mkdir -p "${INCLUDES}/usr/share/aaykra/brand"
install -m 0644 "${ASSETS}/brand/aaykra-mark.svg" \
    "${INCLUDES}/usr/share/aaykra/brand/aaykra-mark.svg"
install -m 0644 "${ASSETS}/brand/aaykra-mark-mono.svg" \
    "${INCLUDES}/usr/share/aaykra/brand/aaykra-mark-mono.svg"
install -m 0644 "${ASSETS}/brand/aaykra-lockup.svg" \
    "${INCLUDES}/usr/share/aaykra/brand/aaykra-lockup.svg"
render_png "${ASSETS}/brand/aaykra-mark.svg" \
    "${INCLUDES}/usr/share/aaykra/brand/aaykra-mark-96.png" 96 96
render_png "${ASSETS}/brand/aaykra-mark.svg" \
    "${INCLUDES}/usr/share/aaykra/brand/aaykra-mark-256.png" 256 256
render_png "${ASSETS}/brand/aaykra-lockup.svg" \
    "${INCLUDES}/usr/share/aaykra/brand/aaykra-lockup-480x96.png" 480 96

# Application icons in scalable and six fixed sizes.
for icon in "${APP_ICONS[@]}"; do
    source="${ASSETS}/brand/app-icons/${icon}.svg"
    install -D -m 0644 "${source}" \
        "${INCLUDES}/usr/share/icons/hicolor/scalable/apps/${icon}.svg"
    for size in "${ICON_SIZES[@]}"; do
        render_png "${source}" \
            "${INCLUDES}/usr/share/icons/hicolor/${size}x${size}/apps/${icon}.png" \
            "${size}" "${size}"
    done
done

# Boot assets: BIOS splash, GRUB theme backgrounds, Plymouth, Calamares.
install -D -m 0644 "${ASSETS}/boot/syslinux-splash.svg" \
    "${CONFIG_DIR}/bootloaders/splash.svg"

for directory in \
    "${INCLUDES}/usr/share/grub/themes/aaykra" \
    "${BINARY}/boot/grub/themes/aaykra"; do
    render_png "${ASSETS}/boot/grub-background.svg" \
        "${directory}/background.png" 1920 1080
    render_png "${ASSETS}/brand/aaykra-mark-mono.svg" \
        "${directory}/logo.png" 256 256
done

render_png "${ASSETS}/boot/plymouth-mark.svg" \
    "${INCLUDES}/usr/share/plymouth/themes/aaykra/logo.png" 96 96
base_spinner="${TMP_DIR}/spinner-base.png"
rsvg-convert -w 64 -h 64 -o "${base_spinner}" \
    "${ASSETS}/boot/plymouth-spinner.svg"
mkdir -p "${INCLUDES}/usr/share/plymouth/themes/aaykra"
rm -f "${INCLUDES}/usr/share/plymouth/themes/aaykra"/spinner-*.png
for number in {00..23}; do
    angle=$((10#${number} * 15))
    "${MAGICK[@]}" "${base_spinner}" \
        -background none -rotate "${angle}" \
        -gravity center -crop 64x64+0+0 +repage -strip \
        "${INCLUDES}/usr/share/plymouth/themes/aaykra/spinner-${number}.png"
done

render_png "${ASSETS}/boot/calamares-background.svg" \
    "${INCLUDES}/etc/calamares/branding/aaykra/background.png" 1920 1080
render_png "${ASSETS}/brand/aaykra-mark.svg" \
    "${INCLUDES}/etc/calamares/branding/aaykra/logo.png" 128 128
render_png "${ASSETS}/brand/aaykra-lockup.svg" \
    "${INCLUDES}/etc/calamares/branding/aaykra/welcome.png" 480 96
render_jpeg "${ASSETS}/boot/slideshow/01-fast.svg" \
    "${INCLUDES}/etc/calamares/branding/aaykra/slide-01.jpg" 1200 675 92
render_jpeg "${ASSETS}/boot/slideshow/02-familiar.svg" \
    "${INCLUDES}/etc/calamares/branding/aaykra/slide-02.jpg" 1200 675 92
render_jpeg "${ASSETS}/boot/slideshow/03-yours.svg" \
    "${INCLUDES}/etc/calamares/branding/aaykra/slide-03.jpg" 1200 675 92

# Wallpapers. Remove only generated JPEGs, then rebuild from the manifest.
WALLPAPER_DIR="${INCLUDES}/usr/share/backgrounds/aaykra"
THUMBNAIL_DIR="${WALLPAPER_DIR}/thumbnails"
mkdir -p "${THUMBNAIL_DIR}"
find "${WALLPAPER_DIR}" -maxdepth 1 -type f -name '*.jpg' -delete
find "${THUMBNAIL_DIR}" -maxdepth 1 -type f -name '*.jpg' -delete
WALLPAPER_TSV="${TMP_DIR}/wallpapers.tsv"
python3 - write "${WALLPAPER_MANIFEST}" "${REPO_ROOT}" "${INCLUDES}" \
    "${WALLPAPER_JSON}" "${WALLPAPER_TSV}" \
    "${AAYKRA_DEFAULT_WALLPAPER_LIGHT}" "${AAYKRA_DEFAULT_WALLPAPER_DARK}" <<'PY'
import json
import pathlib
import sys

(
    _mode,
    manifest_path,
    repo_root,
    includes,
    json_path,
    tsv_path,
    default_light,
    default_dark,
) = sys.argv[1:9]
repo_root = pathlib.Path(repo_root)
includes = pathlib.Path(includes)
manifest_path = pathlib.Path(manifest_path)
json_path = pathlib.Path(json_path)
tsv_path = pathlib.Path(tsv_path)

manifest = json.loads(manifest_path.read_text(encoding="utf-8"))
if manifest.get("schema") != 1:
    raise SystemExit("E: wallpaper manifest schema must be 1")
entries = manifest.get("wallpapers")
if not isinstance(entries, list) or not entries:
    raise SystemExit("E: wallpaper manifest must contain a non-empty wallpapers list")

ids = set()
runtime = []
tsv_lines = []
for entry in entries:
    required = {"id", "name", "mode", "pair", "source", "installed", "thumbnail"}
    missing = required - set(entry)
    if missing:
        raise SystemExit(f"E: wallpaper entry missing {sorted(missing)}")
    wallpaper_id = entry["id"]
    if wallpaper_id in ids:
        raise SystemExit(f"E: duplicate wallpaper id: {wallpaper_id}")
    ids.add(wallpaper_id)
    if entry["mode"] not in {"light", "dark"}:
        raise SystemExit(f"E: wallpaper {wallpaper_id} has invalid mode")
    if not entry["name"]:
        raise SystemExit(f"E: wallpaper {wallpaper_id} has no name")
    source = (repo_root / entry["source"]).resolve()
    try:
        source.relative_to((repo_root / "assets").resolve())
    except ValueError:
        raise SystemExit(f"E: wallpaper source escapes assets/: {source}")
    if source.suffix.lower() != ".svg" or not source.is_file():
        raise SystemExit(f"E: wallpaper source missing or not SVG: {entry['source']}")
    installed = entry["installed"]
    thumbnail = entry["thumbnail"]
    if not installed.startswith("/usr/share/backgrounds/aaykra/") or not installed.endswith(".jpg"):
        raise SystemExit(f"E: invalid installed wallpaper path: {installed}")
    if not thumbnail.startswith("/usr/share/backgrounds/aaykra/thumbnails/") or not thumbnail.endswith(".jpg"):
        raise SystemExit(f"E: invalid wallpaper thumbnail path: {thumbnail}")
    runtime.append(
        {
            "id": wallpaper_id,
            "name": entry["name"],
            "mode": entry["mode"],
            "pair": entry["pair"],
            "path": installed,
            "thumbnail": thumbnail,
        }
    )
    tsv_lines.append(
        "\t".join(
            [
                wallpaper_id,
                str(source),
                str(includes / installed.lstrip("/")),
                str(includes / thumbnail.lstrip("/")),
            ]
        )
    )

for entry in entries:
    if entry["pair"] not in ids:
        raise SystemExit(f"E: wallpaper {entry['id']} pairs with unknown {entry['pair']}")
    if entry["pair"] == entry["id"]:
        raise SystemExit(f"E: wallpaper {entry['id']} pairs with itself")
    pair = next(item for item in entries if item["id"] == entry["pair"])
    if pair["pair"] != entry["id"]:
        raise SystemExit(f"E: wallpaper pair is not reciprocal: {entry['id']}")
    if pair["mode"] == entry["mode"]:
        raise SystemExit(f"E: wallpaper pair must cross modes: {entry['id']}")

light = sum(1 for item in entries if item["mode"] == "light")
dark = len(entries) - light
if light != 3 or dark != 3:
    raise SystemExit(f"E: expected 3 light and 3 dark wallpapers, found {light}/{dark}")
for wallpaper_id, expected_mode in ((default_light, "light"), (default_dark, "dark")):
    matches = [item for item in entries if item["id"] == wallpaper_id]
    if not matches:
        raise SystemExit(f"E: default wallpaper id missing from manifest: {wallpaper_id}")
    if matches[0]["mode"] != expected_mode:
        raise SystemExit(f"E: default wallpaper {wallpaper_id} must be {expected_mode}")

payload = {"schema": 1, "wallpapers": runtime}
json_path.parent.mkdir(parents=True, exist_ok=True)
json_path.write_text(json.dumps(payload, indent=2) + "\n", encoding="utf-8")
tsv_path.write_text("\n".join(tsv_lines) + "\n", encoding="utf-8")
print(f"  wallpapers: {light} light + {dark} dark, JSON written")
PY

while IFS=$'\t' read -r wallpaper_id source installed thumbnail; do
    [[ -n "${wallpaper_id}" ]] || continue
    render_jpeg "${source}" "${installed}" 3840 2160 92
    render_jpeg "${source}" "${thumbnail}" 480 270 85
done <"${WALLPAPER_TSV}"

# Verify all generated files and the JSON before returning success.
"${REPO_ROOT}/scripts/render-assets.sh" --check
