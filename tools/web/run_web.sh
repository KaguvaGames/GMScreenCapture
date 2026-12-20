#!/bin/bash
# Builds the GMScreenCapture demo for HTML5 (Igor), serves it and runs the autotest in headless Edge:
# plan_autotest.json. Laptop (Windows, Git Bash):  bash tools/web/run_web.sh [work folder]
# The browser captures only tools/web/pattern.html, in a tab it opens itself. NOBUILD=1 uses the last build again.
set -u
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
WORK="${1:-$LOCALAPPDATA/Temp/gmx_gmscreencapture_web}"
WIN_WORK="$(cygpath -w "$WORK")"
mkdir -p "$WORK"
if [ -z "${NOBUILD:-}" ]; then echo "== build"; rm -f "$WORK/out/game.zip"
powershell -NoProfile -ExecutionPolicy Bypass -File "$(cygpath -w "$ROOT/../GameNetworkingSockets/tools/html5_check/build_html5.ps1")" \
    -Project "$(cygpath -w "$ROOT/source/GMScreenCapture_gml/GMScreenCapture.yyp")" -Out "$WIN_WORK"
fi
[ -f "$WORK/out/game.zip" ] || { echo "BUILD FAILED"; grep -iE "error" "$WORK/build.log" | head -20; exit 1; }
rm -rf "$WORK/site"; mkdir -p "$WORK/site"; (cd "$WORK/site" && unzip -q ../out/game.zip); cp "$ROOT/tools/web/pattern.html" "$WORK/site/"
PORT=$((20000 + RANDOM % 20000))
python "$ROOT/../GameNetworkingSockets/tools/html5_check/serve.py" "$WORK/site" $PORT > "$WORK/serve.log" 2>&1 &
SERVER=$!
sleep 1
RUN="$WORK/run_$(date +%H%M%S)"
echo "== run (port $PORT, output $RUN)"
node "$ROOT/tools/web/gsc_cdp.mjs" "http://127.0.0.1:$PORT/index.html${QUERY-?autotest=1}" "$RUN" "${PLAN:-$ROOT/tools/web/plan_autotest.json}"
kill $SERVER 2>/dev/null
grep -E "^\[log\] (GSC|FAKE): |\[exception\]|\[timeout\]|\[eval\]|Unhandled|\[cdp-error\]" "$RUN/console.txt"
