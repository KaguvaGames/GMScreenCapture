#!/bin/bash
# Tests libGMScreenCapture.so on this machine's X11 desktop without GameMaker.   bash tests/run_linux.sh [fake] [cost]
R="$(cd "$(dirname "$0")/.." && pwd)"; W=$(mktemp -d)
export DISPLAY=${DISPLAY:-:0} XAUTHORITY=${XAUTHORITY:-/run/user/$(id -u)/gdm/Xauthority} XDG_RUNTIME_DIR=/run/user/$(id -u)
export DBUS_SESSION_BUS_ADDRESS=${DBUS_SESSION_BUS_ADDRESS:-unix:path=/run/user/$(id -u)/bus}
[[ " $* " = *" fake "* ]] && { BUS="dbus-run-session --"; P=--portal; }
${CXX:-clang++} -std=c++17 -O2 "$R/tests/lib_test.cpp" -o $W/lib_test -lGL -lX11 -ldl || exit 1
export R W P
$BUS bash -c 'GDK_BACKEND=x11 python3 "$R/tools/linux/gsc_helper.py" --save $W --minutes 6 $P > $W/helper.log 2>&1 & H=$!; sleep 2
timeout 330 $W/lib_test "$R/source/GMScreenCapture_gml/extensions/GMScreenCapture/libGMScreenCapture.so" $W "$@"; echo "exit $?"; kill $H 2>/dev/null' _ "$@"
echo "== helper"; tail -${LINES_H:-12} $W/helper.log; rm -rf $W
