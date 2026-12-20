# For whoever changes this next

## Where things are

`source/GMScreenCapture_gml` is the demo project; the extension is in `extensions/GMScreenCapture`.

| | |
|---|---|
| `source/spec.gmidl` | The functions, structs and enums. extgen makes `source/code_gen`, `GMScreenCapture_API` and parts of the `.yy` from it |
| `source/src/core` | `gsc_engine.cpp`: handles, events, regions, the limit of pictures a second, statistics. Knows no system |
| `source/src/platform` | One `Source` for each way of capturing: `gsc_win*`, `gsc_mac.mm`, `gsc_linux.cpp` (X11), `gsc_linux_portal.cpp`, `gsc_none.cpp` (phones) |
| `source/src/graphics` | Drawing a captured picture into GameMaker's surface with Direct3D 11 or OpenGL, with the state put back afterwards |
| `GMScreenCapture.js` | The browser version, written by hand |
| `scripts/GMScreenCapture_Tools` | The GML half: surfaces, drawing, single pictures |
| `scripts/scr_gsc_tests`, `scr_gsc_demo` | The self-test and the demo |

## After a change of spec.gmidl

1. Run extgen (`tools/mac/extgen.sh` on a Mac, then `tools/mac/pull_generated.sh`).
2. Run `tools/patch_extcore_web.pl`, `tools/patch_callbacks_web.py` and `tools/sync_yy.py`. extgen undoes all three each time.
3. Build every library again, and follow the change in `GMScreenCapture.js` by hand.

## Building

Windows `tools/windows/gsc_build.ps1`, Linux `tools/linux/gsc_build.sh`, macOS and iOS `tools/mac/gsc_run_mac.sh` (`ONLY_LIB=1`) and
`gsc_ios_build.sh`, Android `tools/android_libs.sh`. `MAC`, `WIN_HOST` and `LINUX_HOST` are the ssh names of the machines for the scripts that copy to them.
A source file copied back with an old date is not compiled again: touch it.

## Testing

- **With GameMaker:** start the demo with `-autotest`, with `GMSCREENCAPTURE_AUTOTEST=1`, or in a browser with `?autotest=1`. The log ends in
  `RESULT=PASS` or `RESULT=FAIL`. `tools/windows/gsc_run.ps1`, `tools/linux/gsc_run_linux.sh`, `tools/mac/gsc_run_mac.sh`, `tools/web/run_web.sh`.
- **Without GameMaker:** `tests/run_windows.ps1`, `run_linux.sh`, `run_mac.sh`, `run_web.sh` load the finished library and look at its pixels. Quicker,
  and they tell a fault of the library from one of the GML.
- The tests capture only the pattern window of `gsc_helper`, or the game's own window. Keep it so.
- `GSC_TEST_DUPLICATION=1` and `GSC_TEST_FLOAT=1` force Desktop Duplication and the 16-bit way, in a DLL built with `-Test` only. Don't ship that DLL.
- `fake_portal.py` is a made-up desktop portal with a real PipeWire stream, on a D-Bus session of its own.

## Traps

- What `GMScreenCapture_invocation_handler` writes is an **array of packets**: a tag, a 16-bit count, then the packets. The JavaScript must write the same.
- macOS: the capture service sends nothing while a window is minimised or closed, so a timer asks the system for the window's state. On a locked Mac no window
  is drawn: the first picture comes, changes don't.
- macOS: a program's own closed window stays known to the system until the program drops it. It counts as minimised till then.
- macOS with the permission (a person must give it): `bash tools/mac/gsc_test_app.sh` makes "GMScreenCapture Test.app" in `~/gsc_mactest`, the runner
  under its own id. Give the permission to that app (System Settings > Privacy & Security > Screen & System Audio Recording, "+"), and never make it
  again while the permission is wanted: the permission belongs to that signed copy. Then run `GSC_APP="$HOME/gsc_mactest/GMScreenCapture Test.app"
  GSC_HELPER=1 GSC_ENV="GMSCREENCAPTURE_PICKER=person" bash tools/mac/gsc_run_mac.sh ~/gsc_mactest/work`. `tools/mac/gsc_helper.mm` is the other
  program; its note window (hidden from capture) tells the person when to click in the system's picker. `GMSCREENCAPTURE_ONLY=the_pointer,the_picker`
  runs only those parts; `BUILD_ONLY=1` and `NO_BUILD=1` split building from running, so a person waits less.
- macOS helper traps: the lists hold layer-0 windows only, so the helper never raises its pattern above the normal level; and AppKit keeps a closed
  window alive (listed as hidden) while anything holds it, so the helper's `close` starts the helper again in the same process.
- Windows: a capture's pool must be made again when the window changes size, on the thread that made it and the device object (`0x8001010E` otherwise).
  So each capture has one thread that makes, uses and closes every object of Windows. Windows' own threads only leave a note there.
- Windows calls `FrameArrived` with a lock of its own held. Never call into Windows.Graphics.Capture with a lock that this callback also takes: it hung.
- Windows 10: when a window gets or loses its title bar, a running capture goes on with pictures shifted by the invisible border. `again()` starts a new one.
- Windows: the last picture of a closing window is black. It is dropped.
- GML: `real()` refuses the pointers of `os_get_info()`; `real(int64(pointer))` works. Only Windows shows this, as an error box before the game's window.
- GML: a static function called `choose` is never called from its own struct: GameMaker's `choose` is.
- A test that hangs: `lib_test.exe stacks <process id> <folder of the .pdb>` prints where each thread of a program is.
- X11: the Composite pixmap changes with each resize and each time the window is shown again.
- HTML5: pickers must be opened inside the click's own event, so the game's key and mouse events work, a Step event on a timer doesn't always.
- Windows' picker answers "nothing was picked" at once when the window it belongs to isn't in front. So the extension refuses with a clear text.
- What Windows' picker gives may only be used on the thread that opened the picker (`0x8001010E`). So with the picker the capture's thread is an STA with a
  message loop, and opens the picker itself.
- HTML5: without an `ideal` size Chrome and Edge shrink a tab to the size of the screen; `max` alone changes nothing.
- HTML5: a key pressed to open the picker may be let go in another tab. GameMaker then thinks it is still down.
- HTML5 tests: `GSC_GPU=1` uses the real graphics card. Run it in a logged-in desktop session: without one WebGL came and went.
