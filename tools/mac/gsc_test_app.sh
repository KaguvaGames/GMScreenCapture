#!/bin/bash
# Makes "GMScreenCapture Test.app": GameMaker's YoYo Runner under a name and id of its own (com.kaguva.gmscreencapture.test), signed
# for this Mac only. A person can then allow screen recording for this app alone, not for every GameMaker game this Mac runs.
# The permission belongs to the signed program: don't make the app again after it was given, or it is lost. The game's data and the
# extension stay outside the app, so they can change.   bash tools/mac/gsc_test_app.sh [folder]
set -e
W="${1:-$HOME/gsc_mactest}"; RT=$(ls -d /Users/Shared/GameMakerStudio2/Cache/runtimes/runtime-* | sort -V | tail -1)
A="$W/GMScreenCapture Test.app"
rm -rf "$A"; mkdir -p "$W"; cp -R "$RT/mac/YoYo Runner.app" "$A"
P="$A/Contents/Info.plist"
/usr/libexec/PlistBuddy -c "Set :CFBundleIdentifier com.kaguva.gmscreencapture.test" "$P"
/usr/libexec/PlistBuddy -c "Set :CFBundleName GMScreenCapture Test" "$P" 2>/dev/null || /usr/libexec/PlistBuddy -c "Add :CFBundleName string GMScreenCapture Test" "$P"
/usr/libexec/PlistBuddy -c "Delete :CFBundleDisplayName" "$P" 2>/dev/null || true
/usr/libexec/PlistBuddy -c "Add :NSScreenCaptureUsageDescription string The GMScreenCapture self-test captures its own test windows." "$P" 2>/dev/null || true
codesign --force --deep -s - "$A"
codesign -dv "$A" 2>&1 | grep -E "Identifier|Signature"
echo "$A"
