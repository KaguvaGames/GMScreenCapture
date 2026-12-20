# Guide

Every function starts with `screen_capture_`. Those marked **GML** are in `scripts/GMScreenCapture_Tools`.

Functions that do something return a `ScreenCaptureError`: `Ok` is 0, failures are below 0, and `screen_capture_last_error()` says more.
The start functions return a handle above 0, or such a failure.

## A window, from start to end

```gml
// Create
cap = 0;
var _list = screen_capture_get_windows(false);
for (var _i = 0; _i < _list.count; _i++)
    if (_list.windows[_i].id == chosen_id) cap = screen_capture_start_window(chosen_id, undefined, function(_e)
    {
        if (_e.type == ScreenCaptureEventType.Ended) show_debug_message("the window was closed");
        if (_e.type == ScreenCaptureEventType.Failed) show_debug_message(_e.message);
    });
if (cap < 0) show_debug_message(screen_capture_last_error());

// Step
if (cap > 0) screen_capture_update(cap);

// Draw
if (cap > 0) screen_capture_draw(cap, 0, 0, 640, 360);

// Clean Up
if (cap > 0) screen_capture_free(cap);
```

Let the player choose, always: show the list, or use the system's own picker. The picker is the only way in browsers and on Wayland:

```gml
// after a click, so that it also works in a browser
cap = screen_capture_start_picker(ScreenCaptureKind.Monitor + ScreenCaptureKind.Window, undefined, on_capture);
```

## What there is

| Function | |
|---|---|
| `screen_capture_get_version()` | `"GMScreenCapture 1.0.0 (windows)"` |
| `screen_capture_is_supported()` | Can anything be captured on this system? If not, `last_error` says why |
| `screen_capture_supports(feature)` | A `ScreenCaptureFeature`: `Monitors`, `Windows`, `Picker`, `PointerChoice`, `Hdr`, `WindowState` |
| `screen_capture_get_backend()` | A `ScreenCaptureBackend`: what does the work |
| `screen_capture_get_permission()` | A `ScreenCapturePermission`. Asks the player nothing |
| `screen_capture_request_permission()` | macOS: the system's question. Elsewhere it does nothing. After the player has switched the game on in the settings, the game must be started again |
| `screen_capture_get_monitors()` | `{ error, count, monitors }`, each monitor `{ id, name, x, y, width, height, scale, refresh_rate, is_primary, is_hdr }` |
| `screen_capture_get_windows(with_own)` | `{ error, count, windows }`, front to back, each window `{ id, title, app, x, y, width, height, is_minimised, is_own }`. `with_own`: also the game's own windows |
| `screen_capture_last_error_code()`, `screen_capture_last_error()` | The last failure; 0 and `""` when the last call went well |

Places and sizes in the lists are desktop pixels (on macOS points). The picture can be larger: `scale` is 2 on a Retina screen. Ids are
good while the monitor or window is there; don't save them. Titles can hold private things: show them to the player, send them nowhere.

## Captures

| Function | |
|---|---|
| `screen_capture_start_monitor(id, options, callback)` | `options`: a `ScreenCaptureOptions` or `undefined` |
| `screen_capture_start_window(id, options, callback)` | |
| `screen_capture_start_picker(kinds, options, callback)` | The system's own picker. `kinds`: `ScreenCaptureKind` values added up, 0 for everything. `Started` comes when the player has chosen, `Failed` with the error `Cancelled` when not |
| `screen_capture_stop(capture)` | Ends it, also while the picker is open. No event comes from it any more, but one that was already on its way can still arrive in the next frame |
| `screen_capture_shutdown()` | Ends all of them. Runs by itself at the end of the game |
| `screen_capture_get_state(capture)` | A `ScreenCaptureState`: `Closed`, `Starting`, `Running`, `Minimised`, `Ended` |
| `screen_capture_get_width(capture)`, `..._get_height(capture)` | The size of the part the game gets; 0 before the first picture |
| `screen_capture_get_info(capture)` | Everything at once: state, kind, name, sizes, pictures and pictures a second, the time they cost, `is_gpu`, `is_hdr` |
| `screen_capture_set_region(capture, x, y, width, height)` | Only this part, in pixels of the whole picture. Width or height 0: all of it again |
| `screen_capture_set_max_fps(capture, max_fps)` | 0: as many as the screen shows |
| `screen_capture_set_pointer(capture, visible)` | The mouse pointer in the picture |

`ScreenCaptureOptions`: `max_fps`, `pointer`, `region_x`, `region_y`, `region_width`, `region_height`, `hdr`. Give only those you need:

```gml
var _o = new ScreenCaptureOptions();
_o.max_fps = 30;
_o.pointer = false;
```

The callback gets one `ScreenCaptureEvent`: `{ type, capture, error, message, width, height }`. There is no event for each picture.

| `type` | |
|---|---|
| `Started` | The first picture is there |
| `Resized` | The window has another size; the surface follows by itself |
| `Minimised`, `Restored` | The last picture stays meanwhile |
| `Ended` | The window was closed, the monitor unplugged, or the player ended it from the system's own sign. The last picture stays until `free` |
| `Failed` | It never started, or the system stopped it with an error |

## The picture (GML)

| Function | |
|---|---|
| `screen_capture_update(capture)` | Takes the newest picture, if there is one. Once a step. `true`: the surface has changed |
| `screen_capture_draw(capture, x, y, w, h, [fit], [alpha])` | `fit`: `ScreenCaptureFit.Contain` (default), `Cover` or `Stretch` |
| `screen_capture_get_surface(capture)` | The surface in its real size, -1 before the first picture. Don't free it, and ask again each time |
| `screen_capture_get_texture(capture)` | The same as a texture, for `draw_primitive_begin_texture` and `vertex_submit` |
| `screen_capture_free(capture)` | `stop`, and the surface goes too |

## One picture (GML)

`screen_capture_snapshot_monitor(id, options, callback)`, `screen_capture_snapshot_window(id, options, callback)` and
`screen_capture_snapshot_picker(kinds, options, callback)` call back once with `{ error, message, surface, width, height }`. The surface is
yours: free it. They return a handle, and `screen_capture_free(handle)` takes the question back.

```gml
screen_capture_snapshot_window(chosen_id, undefined, function(_shot)
{
    if (_shot.error == 0) { picture = _shot.surface; } else show_debug_message(_shot.message);
});
```

## Bright colours (HDR)

By default a picture of an HDR screen is an ordinary one. With `hdr` the surface is a `surface_rgba16float` in linear light: 1 is the
white of an ordinary screen (80 nits), and brighter colours are above 1. On a screen without HDR, Windows 10 gives 2
for white. Ask `screen_capture_supports(ScreenCaptureFeature.Hdr)` first.

## Good to know

- **A picture of the game's own monitor** shows the game, which shows the picture, and so on: an endless mirror.
- **Cost:** the larger the picture, the more it costs, above all on Linux. `set_region` and `set_max_fps` are the two things that help.
- **Browsers:** call the picker right after a click or a key press. Where the browser allows it (Chrome, Edge), the player stays in the game
  instead of going to the chosen tab. The release of that key may go to the browser's dialog: call `io_clear()` when the
  capture starts. The game's page must use https; inside another site's frame that frame needs `allow="display-capture"`.
