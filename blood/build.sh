#!/bin/sh
# Run from any directory on a machine with the pinned Blood toolchain.
set -eu
cd "$(dirname "$0")/.."
root=$PWD
mkdir -p dist/blood
. ./blood/env.sh
. ./stage.sh
case "$(uname -s)" in
  Darwin) ;;
  Linux) stage_host linux ;;
  *) stage_host windows ;;
esac
blood pkg fetch --frozen
blood test --frozen
out="$root/dist/blood"
case "$(uname -s)" in
 Darwin)
    stage=$(mktemp -d)
    bundle="$stage/Ticker Blood.app"
    mkdir -p "$bundle/Contents/MacOS"
    blood build --frozen -o "$bundle/Contents/MacOS/TickerBlood"
    cat > "$bundle/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>TickerBlood</string>
<key>CFBundleName</key><string>Ticker Blood</string>
<key>CFBundleIdentifier</key><string>local.tickerscope.blood</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleVersion</key><string>1</string>
<key>CFBundleShortVersionString</key><string>1.0</string>
<key>NSHighResolutionCapable</key><true/>
</dict></plist>
PLIST
    plutil -lint "$bundle/Contents/Info.plist"
    codesign --force --sign - "$bundle"
    codesign --verify --strict "$bundle"
    ditto --noextattr "$bundle" "$out/Ticker Blood.app"
    ditto -c -k --keepParent "$bundle" "$out/Ticker-Blood-macOS-$(uname -m).zip"
    ;;
 Linux) blood build --frozen -o "$out/TickerBlood" ;;
 *) blood build --frozen -o "$out/TickerBlood.exe" ;;
esac
