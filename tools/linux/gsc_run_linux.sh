#!/bin/bash
# Runs the demo's autotest on a Linux machine's X11 desktop with the helper (tools/linux/gsc_helper.py).
# The compiled demo must be in ~/run/GMScreenCapture (runner, assets/). GSC_ENV="A=1 B=2" reaches the game.
#   gsc_run_linux.sh fake     also tests the picker, with a made-up desktop portal (fake_portal.py) on a D-Bus session of its own
export DISPLAY=${DISPLAY:-:0} XAUTHORITY=${XAUTHORITY:-/run/user/$(id -u)/gdm/Xauthority} XDG_RUNTIME_DIR=/run/user/$(id -u)
[ -z "$IN" ] && export DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/$(id -u)/bus
D="$(cd "$(dirname "$0")" && pwd)"; S=~/.config/GMScreenCapture; L=$(mktemp)
[ "$1" = fake ] && { export GSC_ENV="GMSCREENCAPTURE_PICKER=fake $GSC_ENV" MORE=--portal; [ -z "$IN" ] && IN=1 exec dbus-run-session -- bash "$0" fake; }
rm -f $S/gmscreencapture_autotest*
GDK_BACKEND=x11 python3 "$D/gsc_helper.py" --minutes 8 $MORE > $L 2>&1 </dev/null & H=$!
R=~/run/GMScreenCapture
(cd $R && env GMSCREENCAPTURE_AUTOTEST=1 $GSC_ENV LD_LIBRARY_PATH="$R/assets:/opt/gmrunner-libs" timeout -k 5 400 ./GMScreenCapture > $R.runner.log 2>&1 </dev/null); echo "exit code: $?"
cat $S/gmscreencapture_autotest_log.txt
kill $H 2>/dev/null; echo "== helper"; cat $L; rm -f $L
