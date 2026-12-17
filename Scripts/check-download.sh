#!/bin/bash
# Test the public link without using GitHub credentials or browser cookies.
set -euo pipefail
cd "$(dirname "$0")/.."
url=https://github.com/rizamohamedt/keystill/releases/latest/download/KeyStill.dmg
tmp=$(mktemp -d "${TMPDIR:-/tmp}/keystill-download.XXXXXXXX")
cleanup() {
    for file in "$tmp/KeyStill.dmg" "$tmp/KeyStill.dmg.sha256"; do
        if [[ -f "$file" ]]; then unlink "$file"; fi
    done
    rmdir "$tmp"
}
trap cleanup EXIT
for suffix in "" ".sha256"; do
    curl -q --fail --location --silent --show-error --retry 3 --connect-timeout 15 \
        --max-time 120 --proto '=https' --proto-redir '=https' \
        --output "$tmp/KeyStill.dmg$suffix" "$url$suffix"
done
actual=$(shasum -a 256 "$tmp/KeyStill.dmg" | cut -d ' ' -f 1)
if [[ "$(cat "$tmp/KeyStill.dmg.sha256")" != "$actual  KeyStill.dmg" ]]; then
    echo "The checksum does not match the public DMG." >&2
    exit 1
fi
if [[ -n "${1:-}" ]]; then cmp "$tmp/KeyStill.dmg" "$1"; fi
echo "Public download matches SHA-256 $actual"
./Scripts/check-image.sh "$tmp/KeyStill.dmg"
