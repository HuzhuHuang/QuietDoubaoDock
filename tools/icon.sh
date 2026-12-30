#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
mkdir -p build/art
swiftc icon/Icon.swift -o build/art/draw
cd build/art
./draw
iconutil -c icns Quiet.iconset -o Quiet.icns
echo 'Review build/art/Quiet.icns and build/art/Quiet.iconset before updating the project artwork.'
