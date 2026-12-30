#!/bin/sh
set -eu
cd "$(dirname "$0")"
app="build/豆包角标助手.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp source/Info.plist "$app/Contents/"
cp icon/Quiet.icns "$app/Contents/Resources/"
/usr/bin/swiftc -swift-version 5 -target arm64-apple-macosx14.0 -O source/*.swift -o "$app/Contents/MacOS/QuietDock"
plutil -lint "$app/Contents/Info.plist"
codesign --force --sign - --timestamp=none --options runtime "$app"
codesign --verify --strict --deep --verbose=2 "$app"
