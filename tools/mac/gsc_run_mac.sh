#!/bin/bash
# Builds the GMScreenCapture demo for macOS with Igor (VM) and runs its autotest in the logged-in desktop session.
#     bash tools/mac/gsc_run_mac.sh [work folder]
# Builds libGMScreenCapture.dylib first (CMake preset macos-release; cmake/ninja on PATH or in ~/tools/bin).
# Igor then makes and signs the .app, which fails over SSH (the keychain is locked), but the game data
# (assets/game.ios + the extension and included files) is done by then and the runner only needs that.
# The runner has no permission for screen recording unless a person gave it, so the windows of other programs are "not checked": the
# game's own window needs none.
set -u
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
WORK="${1:-/tmp/gmx_gmscreencapture}"
export PATH="$HOME/tools/bin:$PATH"
RT=$(ls -d /Users/Shared/GameMakerStudio2/Cache/runtimes/runtime-* | sort -V | tail -1)
IGOR="$RT/bin/igor/osx/arm64/Igor"
UF=$(dirname "$(ls -t "$HOME/Library/Application Support/GameMakerStudio2"/*/licence.plist | head -1)")
YYP="$ROOT/source/GMScreenCapture_gml/GMScreenCapture.yyp"
EXT="$ROOT/source/GMScreenCapture_gml/extensions/GMScreenCapture/source"
BIN="$WORK/bin"; OUT="$WORK/out"
mkdir -p "$WORK" "$OUT"; rm -rf "$BIN" "$WORK/cache" "$WORK/temp"; rm -f "$OUT"/*; mkdir -p "$BIN"

echo "== dylib"
(cd "$EXT" && cmake --preset macos-release > "$OUT/cmake.log" 2>&1 && cmake --build --preset macos-release >> "$OUT/cmake.log" 2>&1) \
    || { echo "DYLIB BUILD FAILED"; grep -E "error" "$OUT/cmake.log" | head -30; tail -5 "$OUT/cmake.log"; exit 1; }
grep -E "warning|error" "$OUT/cmake.log" | head -20
lipo -info "$EXT/../libGMScreenCapture.dylib"
[ "${ONLY_LIB:-}" = 1 ] && exit 0

echo "== igor ($(basename "$RT"))"
(cd "$WORK" && "$IGOR" -j=8 "--project=$YYP" --config=Default "--rp=$RT" "--uf=$UF" "--cache=$WORK/cache" "--temp=$WORK/temp" \
    "--of=$BIN/game.ios" "--tf=$BIN/game.zip" -r=VM -- mac PackageZip > "$OUT/igor.log" 2>&1)
DATA="$BIN/assets/game.ios"
if [ ! -f "$DATA" ]; then echo "COMPILE FAILED"; grep -E "Error|error" "$OUT/igor.log" | head -20; tail -15 "$OUT/igor.log"; exit 1; fi
grep -q "^Error : \|Final Compile...Error" "$OUT/igor.log" && { echo "GML ERRORS"; grep "Error :" "$OUT/igor.log"; exit 1; }
echo "build ok"
# the runner looks for the extension and the included files beside its data file (Igor puts them in bin/, lower-case)
cp "$BIN/assets/game.ios" "$BIN/game.ios"; DATA="$BIN/game.ios"
ls "$BIN" | grep -E "dylib" | tr '\n' ' '; echo

echo "== run"
SAVE="$HOME/Library/Application Support/com.yoyogames.macyoyorunner"
rm -rf "$SAVE"/gmscreencapture_autotest_*
open -n -a "$RT/mac/YoYo Runner.app" --stdout "$OUT/runner.log" --stderr "$OUT/runner.log" --args -game "$DATA" -autotest
sleep 3
SECS=0
while pgrep -f "game $DATA" > /dev/null && [ $SECS -lt 900 ]; do sleep 1; SECS=$((SECS + 1)); done
if pgrep -f "game $DATA" > /dev/null; then pkill -f "game $DATA"; echo "TIMED OUT"; tail -20 "$OUT/runner.log"; fi
cp "$SAVE"/gmscreencapture_autotest_* "$OUT"/ 2>/dev/null
if [ -f "$OUT/gmscreencapture_autotest_log.txt" ]; then cat "$OUT/gmscreencapture_autotest_log.txt"; else echo "NO gmscreencapture_autotest_log.txt (is someone logged in at the Mac?)"; fi
echo "output: $OUT"
