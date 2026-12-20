#!/bin/bash
# Tests GMScreenCapture.js without GameMaker in headless Edge (Git Bash on Windows).   bash tests/run_web.sh <work folder>
R="$(cd "$(dirname "$0")/.." && pwd)"; W="${1:?work folder}"; rm -rf "$W/site"; mkdir -p "$W/site"
cp "$R/tests/web_test.html" "$R/tools/web/pattern.html" "$R/source/GMScreenCapture_gml/extensions/GMScreenCapture/GMScreenCapture.js" "$W/site/"
echo '{"timeout": 240000, "steps": [{"until": "RESULT=", "timeout": 230000}]}' > "$W/plan.json"
P=$((20000 + RANDOM % 20000)); python -m http.server $P --bind 127.0.0.1 --directory "$(cygpath -w "$W/site")" > /dev/null 2>&1 & S=$!; sleep 1
node "$R/tools/web/gsc_cdp.mjs" "http://127.0.0.1:$P/web_test.html" "$(cygpath -w "$W/run")" "$(cygpath -w "$W/plan.json")"
kill $S 2>/dev/null; grep -E "GSC: |exception|timeout|cdp-error" "$W/run/console.txt"; for i in 1 2 3 4 5 6; do rm -rf "$W"/run/profile_* 2>/dev/null && break; sleep 1; done
grep -m1 -o "PICTURE data:image/png;base64,.*" "$W/run/console.txt" | sed 's/.*base64,//' | base64 -d > "$W/wrong.png"; [ -s "$W/wrong.png" ] && echo "the wrong picture: $W/wrong.png" || rm -f "$W/wrong.png"
