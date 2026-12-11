#!/bin/sh
set -eu

cd "$(dirname "$0")"

xcodebuild \
    -project SixTiles.xcodeproj \
    -scheme SixTiles \
    -destination 'platform=macOS' \
    -derivedDataPath .build \
    test "$@"
