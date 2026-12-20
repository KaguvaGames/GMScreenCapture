#!/bin/bash
# Builds the macOS helper (tools/mac/gsc_helper.mm) into <folder>/GscHelper.app.   bash tools/mac/gsc_helper.sh [folder]
set -e
D="$(cd "$(dirname "$0")" && pwd)"; W="${1:-/tmp/gsc_helper}"; A="$W/GscHelper.app/Contents"
rm -rf "$W/GscHelper.app"; mkdir -p "$A/MacOS"
clang++ -std=c++17 -O2 -fobjc-arc "$D/gsc_helper.mm" -framework AppKit -o "$A/MacOS/GscHelper"
printf '<?xml version="1.0"?><plist version="1.0"><dict><key>CFBundleExecutable</key><string>GscHelper</string><key>CFBundleIdentifier</key><string>com.kaguva.gmscreencapture.helper</string><key>CFBundleName</key><string>GMScreenCapture helper</string><key>NSHighResolutionCapable</key><true/></dict></plist>' > "$A/Info.plist"
codesign --force -s - "$W/GscHelper.app"
echo "$W/GscHelper.app"
