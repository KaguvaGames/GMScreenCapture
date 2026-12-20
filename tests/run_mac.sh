#!/bin/bash
# Tests libGMScreenCapture.dylib on this Mac without GameMaker: tests/mac_test.mm.   bash tests/run_mac.sh
R="$(cd "$(dirname "$0")/.." && pwd)"; W=/tmp/gsc_lib_test; A=$W/GscLibTest.app/Contents; rm -rf $W; mkdir -p $A/MacOS
clang++ -std=c++17 -O2 -fobjc-arc -fno-objc-exceptions "$R/tests/mac_test.mm" -framework AppKit -framework OpenGL -o $A/MacOS/GscLibTest || exit 1
printf '<?xml version="1.0"?><plist version="1.0"><dict><key>CFBundleExecutable</key><string>GscLibTest</string><key>CFBundleIdentifier</key><string>com.kaguva.gsclibtest</string><key>NSHighResolutionCapable</key><true/></dict></plist>' > $A/Info.plist
open -n -W -a $W/GscLibTest.app --stdout $W/log.txt --stderr $W/log.txt --args "$R/source/GMScreenCapture_gml/extensions/GMScreenCapture/libGMScreenCapture.dylib" & O=$!
for i in $(seq 90); do kill -0 $O 2>/dev/null || break; sleep 1; done
kill -0 $O 2>/dev/null && { echo "TIMED OUT"; pkill -f $A/MacOS/GscLibTest; }
cat $W/log.txt; rm -rf $W
