#!/bin/bash
# Builds libGMScreenCapture.so (stubs that say "not supported") for every kind of Android processor into AndroidSource/libs, in Git Bash on
# Windows or on Linux. Needs cmake and ninja on the PATH and ANDROID_NDK_HOME (r27 or newer).   bash tools/android_libs.sh <build folder>
cd "$(dirname "$0")/../source/GMScreenCapture_gml/extensions/GMScreenCapture/source" || exit 1
B="${1:?build folder}"; mkdir -p "$B"
T=$(ls -d "$ANDROID_NDK_HOME"/toolchains/llvm/prebuilt/*/bin | head -1)
for a in arm64-v8a armeabi-v7a x86_64; do
    cmake --preset android-$a-release -B "$B/$a" > "$B/$a.log" 2>&1 && cmake --build "$B/$a" -j 4 >> "$B/$a.log" 2>&1 || { echo "FAILED $a"; grep -E "error|Error" -A3 "$B/$a.log" | head -30; exit 1; }
    grep "warning: " "$B/$a.log" | sort -u | head
    S="../AndroidSource/libs/$a/libGMScreenCapture.so"
    "$T"/llvm-strip* --strip-unneeded "$S"
    echo "$a $(wc -c < "$S") bytes, pages $("$T"/llvm-readelf* -lW "$S" | grep LOAD | awk '{print $NF}' | sort -u)"
done
