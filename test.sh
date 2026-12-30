#!/bin/sh
set -eu
cd "$(dirname "$0")"
mkdir -p build
/usr/bin/swiftc -swift-version 5 -O source/Watcher.swift source/Login.swift tests/main.swift -o build/check
./build/check
/usr/bin/swiftc -swift-version 5 -O source/Overlay.swift tests/overlay/main.swift -o build/overlay-check
./build/overlay-check
