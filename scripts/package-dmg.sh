#!/usr/bin/env bash
# Build from the exact ZIP uploaded to Releases, never from an installed app.
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/.." && pwd)
cd "${DIST_DIR:-$ROOT/dist}"
ZIP=SymbolNotch.app.zip
DMG=SymbolNotch.dmg
APP=SymbolNotch.app
unzip -tq "$ZIP"
work=$(mktemp -d "${TMPDIR:-/tmp}/symbolnotch.XXXXXXXX")
mounted=0
cleanup() {
  if [[ $mounted == 1 ]]; then
    hdiutil detach "$work/mount" -quiet || return 1
  fi
  rm -rf "$work"
}
trap cleanup EXIT
mkdir "$work/unpacked" "$work/image" "$work/mount"
ditto -xk "$ZIP" "$work/unpacked"
mv "$work/unpacked/$APP" "$work/image/$APP"
sourceApp="$work/image/$APP"
codesign --verify --strict "$sourceApp"
test "$(plutil -extract CFBundleIdentifier raw "$sourceApp/Contents/Info.plist")" = local.proma.symbol-notch
lipo "$sourceApp/Contents/MacOS/SymbolNotch" -verify_arch arm64
ln -s /Applications "$work/image/Applications"
hdiutil create -quiet -volname SymbolNotch -srcfolder "$work/image" -fs HFS+ -format UDZO "$work/$DMG"
hdiutil verify -quiet "$work/$DMG"
hdiutil attach -quiet -nobrowse -readonly -mountpoint "$work/mount" "$work/$DMG"
mounted=1
test "$(readlink "$work/mount/Applications")" = /Applications
codesign --verify --strict "$work/mount/$APP"
diff -qr "$sourceApp" "$work/mount/$APP"
hdiutil detach -quiet "$work/mount"
mounted=0
mv "$work/$DMG" "$DMG"
shasum -a 256 "$DMG" "$ZIP" > SHA256SUMS
shasum -a 256 -c SHA256SUMS
