# GMScreenCapture

A monitor or another program's window, live inside a GameMaker game or tool: streaming tools, desktop pets, overlays, remote-help
tools, screen magnifiers, recorders. The picture is a surface you draw like any other.

| | How | Choosing |
|---|---|---|
| Windows 10 1903 and newer (x64) | Windows.Graphics.Capture; Desktop Duplication for monitors where that isn't there | lists, or the system's picker |
| macOS 12.3 and newer | ScreenCaptureKit | lists, or the system's picker (macOS 14) |
| Linux on X11 (x64) | Composite, Damage, MIT-SHM | lists, or the desktop portal's picker |
| Linux on Wayland (x64) | the desktop portal with PipeWire | only the portal's picker: Wayland allows nothing else |
| HTML5 | `getDisplayMedia` | only the browser's picker, and only after a click or key |
| Android, iOS | not supported: every function is there and says so | |

- **List** monitors and windows, or let the player choose in the system's own picker. Several captures at once.
- **A part** of the screen, a **limit** of pictures a second, the **mouse pointer** on or off, **one picture** only.
- **Events** when a capture starts, the window changes size, is minimised, comes back or is closed.
- **On the graphics card** on Windows and macOS: the picture never goes through main memory there.
- Sharp (high-DPI) screens in their real pixels. HDR screens on request, in a 16-bit surface.

## When to use it

**A good choice for:**

- Magnifiers, overlays and streaming tools that show a monitor or another program's window live.
- Computer programs that capture several windows at once: a 1280 x 720 window took 0.08 ms of the game's time on Windows.

**Better with something else:**

- A picture of your own game: GameMaker's screen_save or application_surface is enough.
- Video from OBS or another program that sends it: GMSpout (Windows) or GMSyphon (Mac) needs no screen permission.
- Phone games: it isn't supported there. To record your own game's picture on a phone, use GMGameplayClips.

## Quick start

```gml
// Create
cap = 0;

// Key or mouse pressed: the system's picker, where there is one
if (cap <= 0) cap = screen_capture_start_picker(0, undefined, function(_e)
{
    if (_e.type == ScreenCaptureEventType.Failed || _e.type == ScreenCaptureEventType.Ended) show_debug_message(_e.message);
});

// Step
if (cap > 0) screen_capture_update(cap);

// Draw
if (cap > 0) screen_capture_draw(cap, 0, 0, 640, 360);

// Clean Up
if (cap > 0) screen_capture_free(cap);
```

With the lists instead: `screen_capture_get_windows(false)` and `screen_capture_start_window(id, options, callback)`.
Every function, with examples: [docs/GUIDE.md](docs/GUIDE.md). The demo project is `source/GMScreenCapture_gml`.

## Privacy

Other people's screens hold private things, so this is part of the design:

- **Nothing starts by itself.** A capture begins only when the game calls a `start` or `snapshot` function, and ends with `stop`, `free` or
  the end of the game.
- **The system's signs stay.** The extension never hides the coloured border (Windows), the sign in the menu bar (macOS), the desktop's
  indicator (Linux) or the browser's bar, and has no option for it.
- **The system's questions stay.** It can open the macOS permission question and the pickers; it never answers or avoids them.
- **Windows that don't want to be captured aren't.** Where a program asks the system to keep its window out of captures, the picture is
  black or has a hole, or the capture is refused (`NotFound`), and the extension does nothing about it.
- **Nothing is sent and nothing is saved.** There is no network or file code for pictures in it. What the game does with the surface is up to the game:
  tell your players, and ask before you save or send anything.
- Window titles can be private too. Show them to the player, don't log or send them.

Linux on X11 is the exception to know about: X11 itself has no permission question and no sign, so any program can look at any window there.
Please show your players in the game that a capture is running.

## The demo

| A magnifier of the desktop | Six parts of two windows at once |
|---|---|
| ![magnifier](docs/images/magnifier.png) | ![wall](docs/images/wall.png) |

## Results

The self-test captures only its own test pattern and its own window, and compares pixels: colours, size, position, right way up. 2026-12-20,
GameMaker LTS 2026 (runtime 2024.14.4.268):

| | In GameMaker | The library alone | Tested on |
|---|---|---|---|
| Windows | 253 passed, 0 failed (7 runs in a row) | 232 passed, 0 failed; the pointer switched 80 times, each seen within 47 ms; Desktop Duplication 43, 0 failed; 16-bit pictures 207, 0 failed | Windows 10 (19041), a 4K monitor, Intel graphics |
| Linux X11 | 245 passed, 0 failed, 2 can't be checked there | 270 passed, 0 failed | Ubuntu 24.04 in a virtual machine, software graphics; the portal's way with a made-up portal and a real PipeWire stream |
| macOS, with the permission | 241 passed in one whole run; the pointer part, fixed after it, then 3 runs of 10 passed, 0 failed; the system's picker with a person's click: the picked window's pattern right | 381 passed, 0 failed, 1 not checked (screen unlocked, no permission) | macOS 27 on an M1, one 1920 x 1080 monitor (scale 1); the permission was given by a person for the test app only, and taken back after it |
| macOS, locked, no permission | 106 passed, 0 failed, 3 not checked | 17 passed, 0 failed, 2 not checked | the same Mac, screen locked: only the program's own window |
| HTML5 | 109 passed, 0 failed | 100 passed, 0 failed | Edge without a window, capturing a tab |
| Android | 60 passed, 0 failed ("not supported") | | Emulator |
| iOS | 60 passed, 0 failed ("not supported") | | Simulator |

### What a picture costs

| | Game's thread | Extension's own thread | Drawing, graphics card included |
|---|---|---|---|
| Windows, window 1280 x 720 | 0.08 ms | 0.27 ms | 0.18 ms |
| Windows, monitor 3840 x 2160 | 0.29 ms | 0.28 ms | 3.1 ms (integrated graphics) |
| Windows, Desktop Duplication, monitor 3840 x 2160 (only used where Windows.Graphics.Capture is missing) | 18 ms | 17 ms | 17 ms |
| Linux, window 954 x 720 (software graphics) | 2.6 ms | 1.8 ms | 3.4 ms |
| Linux, monitor 1020 x 765 (software graphics) | 2.6 ms | 2.0 ms | 4.0 ms |
| macOS, window 1280 x 720 | 0.07 ms | 0.01 ms | 0.11 ms |
| macOS, monitor 1920 x 1080 | 0.20 ms | 0.01 ms | 0.37 ms |
| Edge, tab 2480 x 1146 | 4 to 9 ms | | |

In these measurements Windows and macOS gave 60 pictures a second, Linux and Edge about 30.

### Never tried

- **macOS:** several monitors, a sharp (Retina) screen, a real HDR screen, an Intel Mac, macOS older than 27. The whole run with the permission was
  done once; the parts that failed in it for reasons of the test (the pointer, the picker) were run again on their own, not the whole run.
- **Linux:** a Wayland desktop, a real desktop's portal dialog, a real graphics card.
- **A real HDR screen** on any system, several monitors, a monitor with a scale other than 1, Windows 11, a computer with two graphics cards.
- **Browsers:** Chrome, Firefox and Safari, the real dialog answered by a person, capturing a window or a monitor instead of a tab.
- Real phones. They get the "not supported" answer only.

### Open question

On Windows, inside the GameMaker demo, between 46 and 60 of a window's 60 pictures a second arrived, different from run to run, once only 35. The
library alone, in a small test program, got all 60 in every run, and counted that it took every picture Windows sent. Why the game gets fewer
was not found.

On macOS, the second picker of the self-test (opened right after the first one was used and stopped) gave `Started` with the game's own window
0.2 seconds after it opened, before the person pressed Esc; the list did show. Only the game's own window was in it, which macOS always allows, so no
other program's picture came. Why macOS answered by itself, and whether a game sees this outside the test, was not found.

## Limits

- Windows: a minimised window sends no new pictures (the last one stays; you get `Minimised`). Windows 10 draws a yellow border around what is captured.
- Windows: the system's picker opens only while the game's window is in front (it is, after a click); otherwise you get an error that says so.
- Windows: Desktop Duplication can show monitors only, and its pictures go through main memory, so a 4K monitor costs much more. Windows may refuse it on
  laptops with two graphics cards.
- macOS: the player must allow *Screen & System Audio Recording* for the game in System Settings and start it again. Without it, only the game's own
  windows (macOS 14.4) and what the player picks in the system's picker work. macOS asks again from time to time.
- macOS: the lists hold ordinary windows only (not windows kept above the others, menus or the Dock). A window its program hid is listed as
  minimised: macOS shows no difference between the two.
- Linux X11: the picture goes through main memory, so large windows cost more. A minimised window shows its last picture.
- Wayland: no lists, and windows have no minimised state.
- Browsers: the player chooses again each time; no lists, no HDR, no minimised state. Phones' browsers have no screen capture. Firefox and Safari
  can't leave the pointer out. The picture comes as video, so colours mix a little at sharp edges. Inside another site's frame the page needs `allow="display-capture"`.
- No sound: pictures only. To record to a video file, use another extension.
- Protected video (films in some players) is black; that is the system's decision.

## Building

The finished libraries are in the extension's folder. To change them: edit `spec.gmidl` and `src/`, run
[extgen](https://github.com/YoYoGames/GMEXT-Tools) and then the scripts in `tools/`; see [docs/HANDOFF.md](docs/HANDOFF.md).

## Support

GMScreenCapture is free, also in games that you sell (see the licence). If it helps your game, you can support Kaguva Games
on Ko-fi: https://ko-fi.com/kaguva. Tips pay for new extensions and test devices. They are never required.

## Licence

Free to use under the terms in [LICENSE](LICENSE). Parts by others: [LICENSE-THIRD-PARTY.txt](LICENSE-THIRD-PARTY.txt).
