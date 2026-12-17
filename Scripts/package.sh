#!/bin/bash
# Build a universal app, optionally skipping the drag-to-install disk image.
set -euo pipefail
cd "$(dirname "$0")/.."

usage() {
    echo "usage: ./Scripts/package.sh [--app-only]"
}
if [[ $# -gt 1 ]]; then usage >&2; exit 64; fi
case "${1:-}" in
    "") app_only=false ;;
    --app-only) app_only=true ;;
    --help|-h) usage; exit 0 ;;
    *) usage >&2; exit 64 ;;
esac

build=(-c release --arch arm64 --arch x86_64)
xcrun swift build "${build[@]}" --product KeyStill
bin=$(xcrun swift build "${build[@]}" --show-bin-path)
xcrun lipo "$bin/KeyStill" -verify_arch arm64 x86_64
plutil -lint Resources/Info.plist

mkdir -p dist
stage=$(mktemp -d "$PWD/dist/.build.XXXXXXXX")
trap 'rm -rf "$stage"' EXIT
app="$stage/KeyStill.app"
image="$stage/KeyStill.dmg"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
install -m 755 "$bin/KeyStill" "$app/Contents/MacOS/"
install -m 644 Resources/Info.plist "$app/Contents/"
# Bundle the layered icon for Tahoe and a full-resolution fallback for older Macs.
xcrun actool "$PWD/Resources/KeyStill.icon" --compile "$app/Contents/Resources" \
    --platform macosx --target-device mac --minimum-deployment-target 14.0 \
    --app-icon KeyStill --output-partial-info-plist "$stage/icon.plist" \
    --output-format human-readable-text --warnings --errors
install -m 644 Resources/KeyStill.icns LICENSE "$app/Contents/Resources/"
codesign --force --sign - --timestamp=none --options runtime "$app"
codesign --verify --all-architectures --strict "$app"

publish_app() {
    if [[ -e dist/KeyStill.app ]]; then mv dist/KeyStill.app "$stage/previous.app"; fi
    mv "$app" dist/
    echo "Built dist/KeyStill.app"
}

if "$app_only"; then
    publish_app
    exit 0
fi

# dmgbuild lays out Finder icons without requiring Apple Events permission.
if command -v dmgbuild >/dev/null; then
    xcrun swift Scripts/MakeBackground.swift "$stage"
    cat > "$stage/layout.py" <<'PY'
import os
root = os.path.dirname(filename)
files = [os.path.join(root, "KeyStill.app")]
symlinks = {"Applications": "/Applications"}
icon = "Resources/KeyStill.icns"
background = os.path.join(root, "Background.png")
window_rect = ((240, 150), (560, 310))
icon_locations = {"KeyStill.app": (136, 175), "Applications": (424, 175)}
icon_size = 108
text_size = 13
format = "UDZO"
PY
    dmgbuild -s "$stage/layout.py" KeyStill "$image"
else
    echo "Building a standard image. Install dmgbuild for the illustrated layout."
    mkdir "$stage/disk"
    ditto "$app" "$stage/disk/KeyStill.app"
    ln -s /Applications "$stage/disk/Applications"
    hdiutil create -volname KeyStill -fs HFS+ -format UDZO -srcfolder "$stage/disk" "$image"
fi
./Scripts/check-image.sh "$image"

publish_app
mv -f "$image" dist/
(cd dist && shasum -a 256 KeyStill.dmg | tee KeyStill.dmg.sha256)
