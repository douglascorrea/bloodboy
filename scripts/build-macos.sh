#!/bin/bash
# Build a self-contained, ad-hoc signed application for the current Mac.
set -euo pipefail
cd "$(dirname "$0")/.."
if [[ $(uname -s) != Darwin ]]; then echo "Packaging requires macOS" >&2; exit 2; fi
if [[ -z ${BLOOD:-} ]] && ! command -v blood >/dev/null && [[ -x .local/toolchain/blood ]]; then
    BLOOD="$PWD/.local/toolchain/blood"
fi
command -v rsvg-convert >/dev/null || { echo "Install librsvg to render the app icon" >&2; exit 2; }
"${BLOOD:-blood}" build --release -o bloodboy
work=$(mktemp -d "${TMPDIR:-/tmp}/bloodboy.XXXXXXXX")
trap 'rm -rf "$work"' EXIT
icons="$work/Bloodboy.iconset"
contents="dist/Bloodboy.app/Contents"
mkdir -p "$icons" "$contents/MacOS" "$contents/Resources"
for size in 16 32 128 256 512; do
    rsvg-convert -w "$size" assets/Bloodboy.svg >"$icons/icon_${size}x${size}.png"
    rsvg-convert -w "$((size * 2))" assets/Bloodboy.svg >"$icons/icon_${size}x${size}@2x.png"
done
iconutil -c icns "$icons" -o "$contents/Resources/Bloodboy.icns"
install -m 755 bloodboy "$contents/MacOS/Bloodboy"
install -m 644 assets/Info.plist "$contents/Info.plist"
plutil -lint "$contents/Info.plist"
codesign --force --sign - --timestamp=none dist/Bloodboy.app
codesign --verify --strict dist/Bloodboy.app
echo "Built $PWD/dist/Bloodboy.app"
