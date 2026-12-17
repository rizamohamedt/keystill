#!/bin/bash
# Check the same copy a user will drag to Applications, without launching it.
set -euo pipefail
image=${1:-dist/KeyStill.dmg}
mount=$(mktemp -d "${TMPDIR:-/tmp}/keystill.XXXXXXXX")
mounted=false
cleanup() {
    if "$mounted"; then hdiutil detach -quiet "$mount"; fi
    rmdir "$mount"
}
trap cleanup EXIT

hdiutil verify -quiet "$image"
hdiutil attach -quiet -nobrowse -readonly -mountpoint "$mount" "$image"
mounted=true
app="$mount/KeyStill.app"
plist="$app/Contents/Info.plist"
test "$(readlink "$mount/Applications")" = "/Applications"
test "$(plutil -extract CFBundleIdentifier raw "$plist")" = "com.rizamohamedt.KeyStill"
test "$(plutil -extract LSUIElement raw "$plist")" = true
test -f "$app/Contents/Resources/Assets.car"
test -f "$app/Contents/Resources/KeyStill.icns"
test -x "$app/Contents/MacOS/KeyStill"
xcrun lipo "$app/Contents/MacOS/KeyStill" -verify_arch arm64 x86_64
codesign --verify --all-architectures --strict "$app"
echo "Verified KeyStill $(plutil -extract CFBundleShortVersionString raw "$plist") for Apple silicon and Intel."
