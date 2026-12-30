#!/bin/sh
# Use a clean copy so the download can't pick up an old build or personal files.
set -eu
cd "$(dirname "$0")/.."
root=$(pwd)
version=$(/usr/bin/plutil -extract CFBundleShortVersionString raw source/Info.plist)
case "$version" in ''|*[!0-9.]*) echo "Invalid version" >&2; exit 1;; esac
name="QuietDoubaoDock-$version-macOS-arm64"
mkdir -p build dist
stage=$(mktemp -d "$root/build/release.XXXXXX")
trap 'rm -rf "$stage"' EXIT
cp -R source icon tests build.sh test.sh "$stage/"
cd "$stage"
./test.sh
./build.sh
mkdir "$name"
cp -R "build/豆包角标助手.app" "$name/"
cp "$root/LICENSE" "$root/docs/INSTALL.txt" "$name/"
/usr/bin/python3 "$root/tools/archive.py" "$name"
/usr/bin/ditto -x -k "$name.zip" check
app="check/$name/豆包角标助手.app"
codesign --verify --deep --strict --verbose=2 "$app"
test -x "$app/Contents/MacOS/QuietDock"
diff -qr "build/豆包角标助手.app" "$app"
/usr/bin/shasum -a 256 "$name.zip" > SHA256SUMS.txt
mv "$name.zip" SHA256SUMS.txt "$root/dist/"
echo "Release files are in dist/"
