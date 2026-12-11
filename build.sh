#!/bin/sh
set -eu

cd "$(dirname "$0")"

xcodebuild \
    -project SixTiles.xcodeproj \
    -scheme SixTiles \
    -configuration Release \
    -destination 'generic/platform=macOS' \
    -derivedDataPath .build \
    build
