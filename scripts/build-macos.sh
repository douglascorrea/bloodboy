#!/bin/bash
# Build a self-contained, ad-hoc signed application for the current Mac.
set -euo pipefail
cd "$(dirname "$0")/.."
if [[ $(uname -s) != Darwin ]]; then echo "Packaging requires macOS" >&2; exit 2; fi
if [[ -z ${BLOOD:-} ]] && ! command -v blood >/dev/null && [[ -x .local/toolchain/blood ]]; then
    BLOOD="$PWD/.local/toolchain/blood"
fi
command -v rsvg-convert >/dev/null || { echo "Install librsvg to render the app icon" >&2; exit 2; }
app=dist/Bloodboy.app
zip="dist/Bloodboy-macOS-$(uname -m).zip"
if [[ -L dist || -L bloodboy || -L $app || -L $zip || -d $zip ]]; then
    echo "Refusing to package through a symlink or overwrite a directory with the ZIP" >&2
    exit 2
fi
if [[ -e $app && $(plutil -extract CFBundleIdentifier raw -o - "$app/Contents/Info.plist") != com.douglascorrea.bloodboy ]]; then
    echo "Move the unrecognized $app out of the way before packaging" >&2
    exit 2
fi
"${BLOOD:-blood}" build --frozen --release -o bloodboy

# Start empty. A previous local build might contain captures or other files.
mkdir -p dist
work=$(mktemp -d "$PWD/dist/.build.XXXXXXXX")
cleanup() {
    if [[ -d $work/previous.app && ! -e $app ]]; then mv "$work/previous.app" "$app"; fi
    rm -rf "$work"
}
trap cleanup EXIT
icons="$work/Bloodboy.iconset"
contents="$work/Bloodboy.app/Contents"
mkdir -p "$icons" "$contents/MacOS" "$contents/Resources/licenses/blood"
for size in 16 32 128 256 512; do
    rsvg-convert -w "$size" assets/Bloodboy.svg >"$icons/icon_${size}x${size}.png"
    rsvg-convert -w "$((size * 2))" assets/Bloodboy.svg >"$icons/icon_${size}x${size}@2x.png"
done
iconutil -c icns "$icons" -o "$contents/Resources/Bloodboy.icns"
install -m 755 bloodboy "$contents/MacOS/Bloodboy"
install -m 644 assets/Info.plist "$contents/Info.plist"
install -m 644 LICENSE "$contents/Resources/LICENSE"
install -m 644 licenses/blood/{LICENSE,THIRD-PARTY-NOTICES.md,UNICODE-LICENSE.txt} "$contents/Resources/licenses/blood/"
plutil -lint "$contents/Info.plist"
codesign --force --sign - --timestamp=none "$work/Bloodboy.app"
codesign --verify --strict "$work/Bloodboy.app"
ditto -c -k --norsrc --keepParent "$work/Bloodboy.app" "$work/app.zip"
if [[ -d $app ]]; then mv "$app" "$work/previous.app"; fi
mv "$work/Bloodboy.app" "$app"
mv "$work/app.zip" "$zip"
echo "Built $PWD/$app and $PWD/$zip"
