// The autotest. It captures only two windows: this game's own, and the one of the helper program that runs beside it (tools/*/gsc_helper),
// both with the same test pattern (demo_pattern). A monitor is only captured with a region on the helper's window, or when that window
// covers all of it. Names of other windows are never written down.

function gt_start()
{
    global.gt_state = { passed: 0, failed: 0, skipped: 0, lines: [], part: "", index: -1, frames: 0, done: false, before: 0, bad: 0, time: 0, wait: undefined, parts: [], s: {}, events: [], seq: 0, helper: false, paint: false, shown: undefined };
    var _t = global.gt_state;
    if (!screen_capture_is_supported()) { _t.parts = [["not supported here", gt_unsupported]]; return; }
    var _p = [["what there is", gt_have], ["wrong arguments", gt_arguments], ["this game's window", gt_own]];
    if (os_browser != browser_not_a_browser) _p = [["what there is", gt_have], ["wrong arguments", gt_arguments], ["a picked tab", gt_web], ["a picture of a tab", gt_web_shot], ["the tab is closed", gt_web_end]];
    else
    {
        array_push(_p, ["the helper", gt_helper], ["another window", gt_window], ["size, minimised, closed", gt_changes], ["a part", gt_region], ["fewer pictures", gt_limit], ["the pointer", gt_pointer],
            ["a monitor", gt_monitor], ["several at once", gt_several], ["single pictures", gt_single], ["bright colours", gt_hdr], ["a window that says no", gt_private], ["the picker", gt_picker], ["what it costs", gt_cost]);
    }
    array_push(_p, ["the end", gt_end]);
    // GMSCREENCAPTURE_ONLY=the_pointer,the_picker: only these parts (and the helper's), for a short run while a person waits
    var _only = environment_get_variable("GMSCREENCAPTURE_ONLY");
    if (_only != "")
    {
        var _want = string_split(_only, ","), _keep = [];
        for (var _i = 0; _i < array_length(_p); _i++) if (_p[_i][0] == "the helper" || array_contains(_want, string_replace_all(_p[_i][0], " ", "_"))) array_push(_keep, _p[_i]);
        _p = _keep;
    }
    _t.parts = _p;
}

/// Call every frame until global.gt_state.done
function gt_step()
{
    var _t = global.gt_state;
    if (_t.done) return;
    _t.frames++;
    if (_t.wait != undefined)
    {
        var _w = _t.wait;
        if (!_w())
        {
            if (get_timer() - _t.time < (gt_person() ? 400000000 : 90000000)) return;
            gt_ok(false, "this never ended");
        }
        _t.wait = undefined;
    }
    if (_t.index >= 0) gt_log($"{_t.part}: {_t.passed + _t.failed - _t.before} checks, {_t.failed - _t.bad} failed, {(get_timer() - _t.time) div 1000} ms");
    _t.index++;
    _t.frames = 0;
    if (_t.index >= array_length(_t.parts)) { _t.part = ""; _t.done = true; return; }
    _t.part = _t.parts[_t.index][0];
    _t.before = _t.passed + _t.failed;
    _t.bad = _t.failed;
    _t.time = get_timer();
    _t.s = {};
    _t.events = [];
    var _f = _t.parts[_t.index][1];
    _t.wait = _f();
}
function gt_log(_line)
{
    array_push(global.gt_state.lines, _line);
    show_debug_message("GSC: " + _line);
    if (!global.demo_auto || os_browser != browser_not_a_browser) return;
    var _f = file_text_open_append("gmscreencapture_autotest_progress.txt"); // how far it came, should it hang or crash
    file_text_write_string(_f, _line);
    file_text_writeln(_f);
    file_text_close(_f);
}
function gt_ok(_good, _what)
{
    if (_good) { global.gt_state.passed++; return true; }
    global.gt_state.failed++;
    if (global.gt_state.failed - global.gt_state.bad <= 12) gt_log($"  FAILED {global.gt_state.part}: {_what}   [{screen_capture_last_error()}]");
    return false;
}
function gt_skip(_what) { global.gt_state.skipped++; gt_log($"  not checked: {_what}"); }
function gt_same(_value, _expected, _what) { return gt_ok(_value == _expected, $"{_what}: \"{_value}\", expected \"{_expected}\""); }
function gt_near(_value, _expected, _slack, _what) { return gt_ok(is_real(_value) && abs(_value - _expected) <= _slack, $"{_what}: {_value}, expected {_expected}"); }
/// An error code, and the same in last_error_code and last_error
function gt_code(_code, _expected, _what) { return gt_ok(_code == _expected && screen_capture_last_error_code() == _expected && (screen_capture_last_error() != "") == (_expected != 0), $"{_what}: {_code}, expected {_expected}"); }
function gt_ms() { return (get_timer() - global.gt_state.time) / 1000; }
/// A callback that writes the events down. Each part has its own list: late events of the one before don't get in
function gt_ear() { return method({ list: global.gt_state.events }, function(_e) { array_push(list, _e); }); }
function gt_heard(_type) { var _l = global.gt_state.events; for (var _i = 0; _i < array_length(_l); _i++) if (_l[_i].type == _type) return _l[_i]; return undefined; }
function gt_forget() { var _l = global.gt_state.events; array_delete(_l, 0, array_length(_l)); }
/// Steps one after the other, for parts that wait: each is called every frame until it returns true. "ms" is the time since the step
/// began. The captures in "caps" are updated every frame
function gt_steps(_steps)
{
    return method({ steps: _steps, at: 0, since: get_timer() }, function()
    {
        var _s = global.gt_state.s, _c = _s[$ "caps"];
        if (_c != undefined) for (var _i = 0; _i < array_length(_c); _i++) if (_c[_i] > 0) screen_capture_update(_c[_i]);
        var _f = steps[at];
        _s.ms = (get_timer() - since) / 1000;
        if (_f(_s) != true) return false;
        at++;
        since = get_timer();
        return at >= array_length(steps);
    });
}
/// Nothing to wait for
function undefined_wait() { return function() { return true; }; }
function gt_wait(_ms) { return method({ len: _ms }, function(_s) { return _s.ms >= len; }); }
function gt_until(_type, _ms = 5000) { return method({ type: _type, len: _ms }, function(_s) { return gt_heard(type) != undefined || _s.ms > len; }); }

// ------------------------------------------------------------------------------------------------ the helper program

/// Asks the helper for something; the answer comes into global.gt_state.s.answer
function gt_ask(_command)
{
    var _t = global.gt_state;
    _t.seq++;
    _t.s.answer = undefined;
    if (file_exists("gmscreencapture_autotest_res.txt")) file_delete("gmscreencapture_autotest_res.txt");
    var _f = file_text_open_write("gmscreencapture_autotest_req.txt");
    file_text_write_string(_f, $"{_t.seq} {_command} end");
    file_text_close(_f);
}
/// True once the answer is there: "ok 1 2 3" becomes ["ok", "1", "2", "3"]
function gt_answered()
{
    var _t = global.gt_state;
    if (_t.s.answer != undefined) return true;
    if (!file_exists("gmscreencapture_autotest_res.txt")) return false;
    var _f = file_text_open_read("gmscreencapture_autotest_res.txt");
    if (_f < 0) return false;
    var _p = string_split(string_trim(file_text_read_string(_f)), " ");
    file_text_close(_f);
    if (array_length(_p) < 3 || _p[0] != string(_t.seq) || array_last(_p) != "end") return false;
    array_delete(_p, 0, 1);
    array_pop(_p);
    _t.s.answer = _p;
    return true;
}
/// A step for gt_steps: a command, until it is answered. The answer to "show" and "frame" is where the window is, and its inside
function gt_do(_command)
{
    return method({ command: _command, asked: false }, function(_s)
    {
        if (!asked) { asked = true; gt_ask(command); return false; }
        if (!gt_answered() && _s.ms < 15000) return false;
        var _a = _s.answer;
        gt_ok(_a != undefined && _a[0] == "ok", $"helper, {command}: {_a}");
        if (_a != undefined && array_length(_a) >= 9) global.gt_state.shown = { x: real(_a[1]), y: real(_a[2]), w: real(_a[3]), h: real(_a[4]), cx: real(_a[5]), cy: real(_a[6]), cw: real(_a[7]), ch: real(_a[8]) };
        return true;
    });
}
function gt_helper()
{
    return gt_steps([
        function(_s) { if (!variable_struct_exists(_s, "answer")) gt_ask("ping"); return gt_answered() || _s.ms > 8000; },
        function(_s)
        {
            global.gt_state.helper = _s.answer != undefined && _s.answer[0] == "ok";
            if (!global.gt_state.helper) gt_skip("windows of another program (no helper is running)");
            return true;
        }]);
}
function gt_can()
{
    if (!global.gt_state.helper) return false;
    if (screen_capture_supports(ScreenCaptureFeature.Windows) && screen_capture_get_permission() != ScreenCapturePermission.Missing) return true;
    gt_skip(screen_capture_get_permission() == ScreenCapturePermission.Missing ? "the player hasn't allowed screen recording" : screen_capture_last_error());
    return false;
}
/// The helper's window in the list
function gt_other()
{
    var _w = screen_capture_get_windows(false);
    for (var _i = 0; _i < _w.count; _i++) if (_w.windows[_i].title == PATTERN_TITLE) return _w.windows[_i];
    return undefined;
}
/// Windows opens its picker only while the game's window is in front, as it is after a click
function gt_front() { return os_type == os_windows && os_browser == browser_not_a_browser ? gt_do("game") : function(_s) { return true; }; }
/// Starts the capture of the helper's window, for parts that only need one
function gt_open(_options = undefined)
{
    return method({ options: _options }, function(_s)
    {
        var _o = gt_other();
        if (_o == undefined) { if (_s.ms < 3000) return false; gt_ok(false, "the helper's window is in the list"); _s.cap = -1; _s.caps = []; return true; }
        gt_forget();
        _s.cap = screen_capture_start_window(_o.id, options, gt_ear());
        _s.caps = [_s.cap];
        gt_ok(_s.cap > 0, $"start {_s.cap}");
        return true;
    });
}
/// Where the pattern begins in the picture of the helper's window: X11 pictures and tabs have no title bar
function gt_inside()
{
    var _g = global.gt_state.shown;
    return screen_capture_get_backend() == ScreenCaptureBackend.X11 ? { x: 0, y: 0 } : { x: _g.cx - _g.x, y: _g.cy - _g.y };
}

// ------------------------------------------------------------------------------------------------ looking at pictures

/// A surface's pixels: at(x, y) gives [r, g, b, a]
function GtPixels(_surface) constructor
{
    // no picture (-1): no pixels, so every check of a colour fails instead of stopping the test
    var _there = _surface != -1 && surface_exists(_surface);
    w = _there ? surface_get_width(_surface) : 0;
    h = _there ? surface_get_height(_surface) : 0;
    wide = _there && surface_get_format(_surface) == surface_rgba16float;
    buf = buffer_create(max(4, w * h * (wide ? 8 : 4)), buffer_fixed, 1);
    if (_there) buffer_get_surface(buf, _surface, 0);
    static at = function(_x, _y)
    {
        if (_x < 0 || _y < 0 || _x >= w || _y >= h) return [-1, -1, -1, -1];
        var _o = (floor(_y) * w + floor(_x)) * (wide ? 8 : 4), _c = [0, 0, 0, 0];
        for (var _i = 0; _i < 4; _i++) _c[_i] = wide ? buffer_peek(buf, _o + _i * 2, buffer_f16) : buffer_peek(buf, _o + _i, buffer_u8);
        return _c;
    };
    static is = function(_x, _y, _color, _slack)
    {
        var _c = at(_x, _y);
        return abs(_c[0] - color_get_red(_color)) <= _slack && abs(_c[1] - color_get_green(_color)) <= _slack && abs(_c[2] - color_get_blue(_color)) <= _slack && _c[3] == 255;
    };
    static free = function() { buffer_delete(buf); };
}
/// How far a colour may be off: macOS turns colours from the window's profile into the screen's and back
function gt_slack() { return os_type == os_macosx ? 26 : (os_browser != browser_not_a_browser ? 12 : 1); }

/// Checks the whole test pattern of _w x _h pixels at _x, _y of a surface. _round: the system cuts this much off the corners
function gt_pattern(_surface, _x, _y, _w, _h, _what, _round = 0)
{
    static _swatches = [ #c86432, #0a141e, #faf0e6, #8000ff, #008080, #ff8000, #404040, #010203];
    if (_surface == -1 || !surface_exists(_surface)) return gt_ok(false, $"{_what}: no picture");
    // a browser sends the picture as video, which mixes the colours of neighbours at an edge: there the points keep away from it
    var _k = os_browser == browser_not_a_browser ? 0 : 4, _in = 39 - _k, _on = 40 + _k;
    var _p = new GtPixels(_surface), _d = gt_slack(), _r = _round, _bad = [];
    var _points = [[_r, _r, #ff0000], [_in, _in, #ff0000], [_w - 1 - _r, _r, #00ff00], [_w - 1 - _in, _in, #00ff00], [_r, _h - 1 - _r, #0000ff], [_in, _h - 1 - _in, #0000ff], [_w - 1 - _r, _h - 1 - _r, #ffff00], [_w - 1 - _in, _h - 1 - _in, #ffff00],
        [_on, _on, #808080], [_w - 1 - _on, _on, #808080], [_on, _h - 1 - _on, #808080], [_w - 1 - _on, _h - 1 - _on, #808080], [59 - _k, 70, #808080], [_w div 2, _h - 60, #808080]];
    for (var _i = 0; _i < 16; _i++) array_push(_points, [60 + _k + _i * 16, 60 + _k, make_color_rgb(_i * 17, _i * 17, _i * 17)], [75 - _k + _i * 16, 79 - _k, make_color_rgb(_i * 17, _i * 17, _i * 17)]);
    for (var _i = 0; _i < 8; _i++) array_push(_points, [60 + _k + _i * 16, 90 + _k, _swatches[_i]], [75 - _k + _i * 16, 109 - _k, _swatches[_i]]);
    for (var _i = 0; _i < 64; _i++) array_push(_points, [60 + _i, 130, _i mod 2 == 0 ? #ffffff : #000000]);
    for (var _i = 0; _i < array_length(_points); _i++)
    {
        var _q = _points[_i];
        if (!_p.is(_x + _q[0], _y + _q[1], _q[2], _d)) array_push(_bad, $"{_q[0]},{_q[1]} is {_p.at(_x + _q[0], _y + _q[1])}, not {color_get_red(_q[2])} {color_get_green(_q[2])} {color_get_blue(_q[2])}");
    }
    var _many = array_length(_bad);
    _p.free();
    if (_many > 4) array_resize(_bad, 4);
    return gt_ok(_many == 0, $"{_what}: {_many} of {array_length(_points)} points are wrong: {_bad}");
}
/// The number the pattern counts, or -1
function gt_counter(_surface, _x, _y)
{
    if (_surface == -1) return -1;
    var _p = new GtPixels(_surface), _n = 0;
    for (var _i = 0; _i < 16; _i++)
    {
        var _c = _p.at(_x + 66 + _i * 12, _y + 158);
        if (_c[0] > 128) _n |= 1 << _i;
    }
    _p.free();
    return _n;
}

// ------------------------------------------------------------------------------------------------ phones

function gt_unsupported()
{
    var _no = ScreenCaptureError.NotSupported, _nothing = function(_e) { gt_ok(false, "an event"); };
    gt_ok(string_pos("GMScreenCapture 1.", screen_capture_get_version()) == 1, screen_capture_get_version());
    gt_same(screen_capture_is_supported(), false, "is_supported");
    gt_ok(screen_capture_last_error_code() == _no && screen_capture_last_error() != "", "the reason");
    for (var _i = 0; _i < 6; _i++) gt_same(screen_capture_supports(_i), false, $"supports {_i}");
    gt_same(screen_capture_get_backend(), ScreenCaptureBackend.None, "backend");
    gt_same(screen_capture_get_permission(), ScreenCapturePermission.NotSupported, "permission");
    gt_same(screen_capture_request_permission(), ScreenCapturePermission.NotSupported, "request_permission");
    var _m = screen_capture_get_monitors(), _w = screen_capture_get_windows(true);
    gt_ok(_m.error == _no && _m.count == 0 && array_length(_m.monitors) == 0, $"monitors {_m}");
    gt_ok(_w.error == _no && _w.count == 0 && array_length(_w.windows) == 0, $"windows {_w}");
    gt_code(screen_capture_start_monitor(1, undefined, _nothing), _no, "start_monitor");
    gt_code(screen_capture_start_window(1, undefined, _nothing), _no, "start_window");
    gt_code(screen_capture_start_picker(0, undefined, _nothing), _no, "start_picker");
    gt_code(screen_capture_snapshot_monitor(1, undefined, _nothing), _no, "snapshot_monitor");
    gt_code(screen_capture_snapshot_window(1, undefined, _nothing), _no, "snapshot_window");
    gt_code(screen_capture_snapshot_picker(0, undefined, _nothing), _no, "snapshot_picker");
    gt_handles();
    screen_capture_shutdown();
    gt_ok(true, "shutdown");
    return function() { return gt_ms() > 300; };
}

/// Every function that takes a handle, with handles that are none
function gt_handles()
{
    var _no = ScreenCaptureError.InvalidHandle, _h = [0, -1, 987654];
    for (var _i = 0; _i < 3; _i++)
    {
        var _c = _h[_i];
        gt_code(screen_capture_stop(_c), _no, "stop");
        gt_code(screen_capture_free(_c), _no, "free");
        gt_code(screen_capture_set_region(_c, 0, 0, 10, 10), _no, "set_region");
        gt_code(screen_capture_set_max_fps(_c, 10), _no, "set_max_fps");
        gt_code(screen_capture_set_pointer(_c, true), _no, "set_pointer");
        gt_same(screen_capture_get_state(_c), ScreenCaptureState.Closed, "state");
        gt_same(screen_capture_get_width(_c), 0, "width");
        gt_same(screen_capture_get_height(_c), 0, "height");
        gt_same(screen_capture_get_info(_c).error, _no, "info");
        gt_same(screen_capture_update(_c), false, "update");
        gt_same(screen_capture_get_surface(_c), -1, "surface");
        gt_same(screen_capture_get_texture(_c), -1, "texture");
        gt_same(screen_capture_draw(_c, 0, 0, 10, 10), false, "draw");
    }
}

// ------------------------------------------------------------------------------------------------ without a capture

function gt_have()
{
    gt_ok(string_pos("GMScreenCapture 1.", screen_capture_get_version()) == 1, screen_capture_get_version());
    var _b = screen_capture_get_backend(), _text = "";
    gt_ok(_b > 0 && _b <= 6, $"backend {_b}");
    var _names = ["monitors", "windows", "picker", "pointer", "hdr", "window state"];
    for (var _i = 0; _i < 6; _i++)
    {
        var _has = screen_capture_supports(_i);
        gt_same(screen_capture_last_error() == "", _has, $"a reason for {_names[_i]}");
        _text += $" {_names[_i]} {_has ? "yes" : "no"},";
    }
    gt_log($"  {screen_capture_get_version()}, backend {_b}, permission {screen_capture_get_permission()}:{_text}");
    gt_same(screen_capture_supports(-1), false, "supports -1");
    gt_same(screen_capture_last_error_code(), ScreenCaptureError.InvalidArgument, "supports -1");
    gt_same(screen_capture_supports(6), false, "supports 6");
    var _p = screen_capture_get_permission();
    gt_ok(_p >= 0 && _p < ScreenCapturePermission.NotSupported, $"permission {_p}");
    var _m = screen_capture_get_monitors(), _w = screen_capture_get_windows(true), _first = 0;
    if (!screen_capture_supports(ScreenCaptureFeature.Monitors)) gt_ok(_m.error == ScreenCaptureError.NotSupported && _m.count == 0, "monitors aren't told");
    else
    {
        gt_same(_m.error, 0, "monitors");
        if (gt_ok(_m.count > 0 && array_length(_m.monitors) == _m.count, $"{_m.count} monitors")) for (var _i = 0; _i < _m.count; _i++)
        {
            var _a = _m.monitors[_i];
            gt_log($"  monitor {_i + 1}: {_a.x},{_a.y} {_a.width}x{_a.height}, scale {_a.scale}, {_a.refresh_rate} Hz, hdr {_a.is_hdr}");
            gt_ok(_a.width > 100 && _a.height > 100 && _a.scale >= 0.5 && _a.scale <= 4 && _a.id != 0, "a sane monitor");
            gt_ok(_a.refresh_rate == 0 || (_a.refresh_rate > 20 && _a.refresh_rate < 1000), $"refresh rate {_a.refresh_rate}");
            if (_a.is_primary) _first++;
        }
        gt_same(_first, 1, "one primary monitor");
    }
    if (!screen_capture_supports(ScreenCaptureFeature.Windows)) gt_ok(_w.error == ScreenCaptureError.NotSupported && _w.count == 0, "windows aren't told");
    else
    {
        gt_ok(_w.error == 0 && _w.count == array_length(_w.windows), $"windows {_w.error}");
        var _own = 0, _others = screen_capture_get_windows(false), _seen = {}, _twice = 0;
        for (var _i = 0; _i < _w.count; _i++)
        {
            var _o = _w.windows[_i];
            if (_o.is_own) { _own++; gt_ok(_o.width >= 600 && _o.height >= 300, $"this window {_o.width}x{_o.height}"); }
            if (variable_struct_exists(_seen, string(_o.id))) _twice++;
            _seen[$ string(_o.id)] = true;
            if (_o.width < 1 || _o.height < 1) gt_ok(false, "a window without a size");
        }
        gt_same(_twice, 0, "windows that are in the list twice");
        gt_ok(_own >= 1, "this game's window is in the list");
        for (var _i = 0; _i < _others.count; _i++) if (_others.windows[_i].is_own) gt_ok(false, "with_own = false");
        gt_log($"  {_w.count} windows, {_own} of this game");
    }
    return undefined_wait();
}

function gt_arguments()
{
    var _bad = ScreenCaptureError.InvalidArgument, _e = gt_ear(), _o = [demo_options({ max_fps: -1 }), demo_options({ max_fps: 1001 }), demo_options({ max_fps: NaN }), demo_options({ max_fps: infinity }), demo_options({ region_width: -1 }), demo_options({ region_x: 5000000, region_width: 10, region_height: 10 })];
    gt_handles();
    for (var _i = 0; _i < array_length(_o); _i++)
    {
        gt_code(screen_capture_start_monitor(1, _o[_i], _e), _bad, $"start_monitor {_o[_i]}");
        gt_code(screen_capture_start_window(1, _o[_i], _e), _bad, $"start_window {_o[_i]}");
        gt_code(screen_capture_start_picker(0, _o[_i], _e), _bad, $"start_picker {_o[_i]}");
    }
    var _ids = [0, -1, 3, 987654321, power(10, 300), NaN];
    var _m = screen_capture_supports(ScreenCaptureFeature.Monitors) ? ScreenCaptureError.NotFound : ScreenCaptureError.NotSupported;
    var _w = screen_capture_supports(ScreenCaptureFeature.Windows) ? ScreenCaptureError.NotFound : ScreenCaptureError.NotSupported;
    if (screen_capture_get_permission() == ScreenCapturePermission.Missing) { _m = ScreenCaptureError.PermissionNeeded; _w = _m; }
    for (var _i = 0; _i < 6; _i++)
    {
        gt_code(screen_capture_start_monitor(_ids[_i], undefined, _e), _m, $"a monitor there isn't {_ids[_i]}");
        gt_code(screen_capture_start_window(_ids[_i], demo_options({}), _e), _w, $"a window there isn't {_ids[_i]}");
    }
    gt_code(screen_capture_snapshot_monitor(7, undefined, _e), _m, "snapshot of a monitor there isn't");
    if (screen_capture_supports(ScreenCaptureFeature.Picker)) { gt_code(screen_capture_start_picker(8, undefined, _e), _bad, "kinds 8"); gt_code(screen_capture_start_picker(-1, undefined, _e), _bad, "kinds -1"); }
    if (os_browser != browser_not_a_browser) gt_code(screen_capture_start_picker(0, undefined, _e), ScreenCaptureError.NeedsClick, "the picker without a click");
    gt_same(array_length(global.gt_state.events), 0, "events");
    return undefined_wait();
}

// ------------------------------------------------------------------------------------------------ this game's own window

function gt_own()
{
    if (!screen_capture_supports(ScreenCaptureFeature.Windows)) { gt_skip(screen_capture_last_error()); return undefined_wait(); }
    global.gt_state.paint = true;
    return gt_steps([
        gt_wait(500),
        function(_s)
        {
            var _w = screen_capture_get_windows(true), _best = undefined;
            for (var _i = 0; _i < _w.count; _i++) { var _o = _w.windows[_i]; if (_o.is_own && (_best == undefined || _o.width * _o.height > _best.width * _best.height)) _best = _o; }
            _s.own = _best;
            if (!gt_ok(_best != undefined, "this window")) { _s.caps = []; _s.cap = 0; return true; }
            _s.cap = screen_capture_start_window(_best.id, demo_options({ pointer: false }), gt_ear());
            _s.caps = [_s.cap];
            gt_ok(_s.cap > 0, $"start {_s.cap}");
            gt_same(screen_capture_get_state(_s.cap), ScreenCaptureState.Starting, "state");
            gt_same(screen_capture_get_surface(_s.cap), -1, "no picture yet");
            return true;
        },
        gt_until(ScreenCaptureEventType.Started),
        gt_wait(400),
        function(_s)
        {
            if (_s.cap <= 0) return true;
            var _f = screen_capture_get_info(_s.cap), _b = screen_capture_get_surface(_s.cap);
            gt_ok(_f.state == ScreenCaptureState.Running && _f.kind == ScreenCaptureKind.Window, $"state {_f.state}, kind {_f.kind}");
            gt_log($"  {_f.width}x{_f.height}, {_f.pictures} pictures, gpu {_f.is_gpu}");
            if (_b == -1) { gt_ok(false, "a picture"); return true; }
            // the client area is at the bottom middle of the window
            var _k = max(1, round(_f.width / _s.own.width)), _cw = window_get_width(), _ch = window_get_height();
            if (_cw != DEMO_W || _ch != DEMO_H || _k != 1) { gt_skip($"the pattern, at a scale of {_k} and {_cw}x{_ch}"); return true; }
            var _x = screen_capture_get_backend() == ScreenCaptureBackend.X11 ? 0 : (_f.width - _cw) div 2, _y = _f.height - _ch - (os_type == os_windows ? _x : 0);
            gt_pattern(_b, _x, _y, _cw, _ch, "this window's picture", os_type == os_macosx ? 14 : 0);
            _s.first = gt_counter(_b, _x, _y);
            _s.then = screen_capture_get_info(_s.cap).pictures;
            _s.px = _x;
            _s.py = _y;
            return true;
        },
        gt_wait(500),
        function(_s)
        {
            if (!variable_struct_exists(_s, "first")) {}
            else if (os_type == os_macosx && screen_capture_get_info(_s.cap).pictures == _s.then) { gt_skip("that the picture lives: no new one came (a Mac with a locked screen draws no windows)"); }
            else gt_ok(gt_counter(screen_capture_get_surface(_s.cap), _s.px, _s.py) > _s.first, $"the picture lives: {_s.first}");
            if (_s.cap > 0) { gt_code(screen_capture_free(_s.cap), 0, "free"); gt_same(screen_capture_get_state(_s.cap), ScreenCaptureState.Closed, "closed"); }
            global.gt_state.paint = false;
            return true;
        }]);
}

// ------------------------------------------------------------------------------------------------ the helper's window

function gt_window()
{
    if (!gt_can()) return undefined_wait();
    return gt_steps([
        gt_do("show 60 90 640 400"),
        gt_open(),
        gt_until(ScreenCaptureEventType.Started),
        gt_wait(300),
        function(_s)
        {
            var _e = gt_heard(ScreenCaptureEventType.Started), _f = screen_capture_get_info(_s.cap);
            if (!gt_ok(_e != undefined, "Started")) return true;
            gt_ok(_e.capture == _s.cap && _e.error == 0 && _e.width == _f.source_width && _e.height == _f.source_height, $"{_e}");
            gt_same(_f.source_width, 640, "width");
            gt_same(_f.source_height, 400, "height");
            gt_ok(screen_capture_get_width(_s.cap) == 640 && screen_capture_get_height(_s.cap) == 400, "get_width, get_height");
            gt_ok(_f.error == 0 && _f.name == PATTERN_TITLE && _f.kind == ScreenCaptureKind.Window && !_f.is_hdr, $"info {_f}");
            gt_pattern(screen_capture_get_surface(_s.cap), 0, 0, 640, 400, "its picture");
            gt_ok(screen_capture_get_texture(_s.cap) != -1, "texture");
            _s.was = gt_counter(screen_capture_get_surface(_s.cap), 0, 0);
            // what is drawn with the three fits: the pattern's corners, seen through a surface
            var _t = surface_create(200, 200);
            for (var _i = 0; _i < 3; _i++)
            {
                surface_set_target(_t);
                draw_clear(c_black);
                gt_same(screen_capture_draw(_s.cap, 0, 0, 200, 200, _i), true, "draw");
                surface_reset_target();
                var _a = surface_getpixel(_t, 3, 3), _b = surface_getpixel(_t, 3, 42), _r = [[0, 1], [0, 0], [1, 0]][_i];
                gt_ok((color_get_red(_a) > 200 && color_get_blue(_a) < 60) == (_r[0] == 1) && (color_get_red(_b) > 200 && color_get_blue(_b) < 60) == (_r[1] == 1), $"fit {_i}: {color_get_red(_a)} {color_get_blue(_a)}, {color_get_red(_b)} {color_get_blue(_b)}");
            }
            surface_free(_t);
            return true;
        },
        gt_wait(1000),
        function(_s)
        {
            var _f = screen_capture_get_info(_s.cap), _n = gt_counter(screen_capture_get_surface(_s.cap), 0, 0);
            gt_ok(_n > _s.was, $"the picture lives: {_s.was}, then {_n}");
            gt_ok(_f.fps >= 15 && _f.fps <= 250, $"{_f.fps} pictures a second");
            gt_ok(_f.shown > 10 && _f.pictures >= _f.shown && _f.skipped >= 0, $"{_f.pictures} pictures, {_f.shown} shown");
            gt_log($"  640x400: {_f.fps} a second, game {string_format(_f.game_ms, 1, 3)} ms, thread {string_format(_f.thread_ms, 1, 3)} ms, gpu {_f.is_gpu}");
            // a surface that got lost comes back with the last picture
            surface_free(screen_capture_get_surface(_s.cap));
            gt_pattern(screen_capture_get_surface(_s.cap), 0, 0, 640, 400, "after the surface was lost");
            gt_code(screen_capture_free(_s.cap), 0, "free");
            return true;
        },
        // with a title bar, partly outside the screen, behind this game
        gt_do("frame 60 200 500 300"),   // on the screen first: a window doesn't paint what is outside
        gt_do("frame -40 200 500 300"),
        gt_open(demo_options({ pointer: false })),
        gt_until(ScreenCaptureEventType.Started),
        gt_wait(300),
        function(_s)
        {
            var _g = global.gt_state.shown, _in = gt_inside(), _f = screen_capture_get_info(_s.cap), _x11 = screen_capture_get_backend() == ScreenCaptureBackend.X11;
            gt_ok(_g.cw == 500 && _g.ch == 300, $"the helper's window {_g}");
            gt_same(_f.source_width, _x11 ? _g.cw : _g.w, "width with the title bar");
            gt_same(_f.source_height, _x11 ? _g.ch : _g.h, "height with the title bar");
            gt_pattern(screen_capture_get_surface(_s.cap), _in.x, _in.y, 500, 300, "with a title bar", os_type == os_macosx ? 14 : 0);
            screen_capture_free(_s.cap);
            return true;
        }]);
}

function gt_changes()
{
    if (!gt_can()) return undefined_wait();
    return gt_steps([
        gt_do("show 80 80 480 320"),
        gt_open(),
        gt_until(ScreenCaptureEventType.Started),
        gt_do("show 120 100 700 360"),
        gt_until(ScreenCaptureEventType.Resized),
        gt_wait(400),
        function(_s)
        {
            var _e = gt_heard(ScreenCaptureEventType.Resized);
            gt_ok(_e != undefined, "Resized");
            gt_ok(screen_capture_get_width(_s.cap) == 700 && screen_capture_get_height(_s.cap) == 360, $"new size {screen_capture_get_width(_s.cap)}x{screen_capture_get_height(_s.cap)}");
            gt_pattern(screen_capture_get_surface(_s.cap), 0, 0, 700, 360, "bigger");
            return true;
        },
        gt_do("show 120 100 401 301"),
        gt_wait(600),
        function(_s) { gt_pattern(screen_capture_get_surface(_s.cap), 0, 0, 401, 301, "smaller, odd numbers"); gt_forget(); return true; },
        gt_do("minimise"),
        gt_until(ScreenCaptureEventType.Minimised, 3000),
        function(_s)
        {
            gt_ok(gt_heard(ScreenCaptureEventType.Minimised) != undefined, "Minimised");
            gt_same(screen_capture_get_state(_s.cap), ScreenCaptureState.Minimised, "state");
            var _o = gt_other();
            gt_ok(_o != undefined && _o.is_minimised, "the list says so too");
            gt_pattern(screen_capture_get_surface(_s.cap), 0, 0, 401, 301, "the last picture stays");
            return true;
        },
        gt_do("restore"),
        gt_until(ScreenCaptureEventType.Restored, 3000),
        gt_wait(700),
        function(_s)
        {
            gt_ok(gt_heard(ScreenCaptureEventType.Restored) != undefined, "Restored");
            gt_same(screen_capture_get_state(_s.cap), ScreenCaptureState.Running, "state");
            gt_pattern(screen_capture_get_surface(_s.cap), 0, 0, 401, 301, "back again");
            _s.was = gt_counter(screen_capture_get_surface(_s.cap), 0, 0);
            return true;
        },
        gt_wait(500),
        function(_s) { gt_ok(gt_counter(screen_capture_get_surface(_s.cap), 0, 0) > _s.was, "it lives again"); gt_forget(); return true; },
        gt_do("close"),
        gt_until(ScreenCaptureEventType.Ended, 4000),
        function(_s)
        {
            gt_ok(gt_heard(ScreenCaptureEventType.Ended) != undefined, "Ended");
            gt_same(screen_capture_get_state(_s.cap), ScreenCaptureState.Ended, "state");
            gt_ok(gt_other() == undefined, "it left the list");
            gt_pattern(screen_capture_get_surface(_s.cap), 0, 0, 401, 301, "the last picture stays");
            gt_code(screen_capture_free(_s.cap), 0, "free");
            _s.seen = array_length(global.gt_state.events);
            return true;
        },
        gt_wait(300),
        function(_s) { gt_same(array_length(global.gt_state.events), _s.seen, "no events after the end"); return true; }]);
}

function gt_region()
{
    if (!gt_can()) return undefined_wait();
    return gt_steps([
        gt_do("show 60 90 640 400"),
        gt_open(demo_options({ region_x: 600, region_y: 0, region_width: 40, region_height: 40 })),
        gt_until(ScreenCaptureEventType.Started),
        gt_wait(200),
        function(_s)
        {
            var _f = screen_capture_get_info(_s.cap), _p = new GtPixels(screen_capture_get_surface(_s.cap));
            gt_ok(_f.x == 600 && _f.y == 0 && _f.width == 40 && _f.height == 40 && _f.source_width == 640, $"info {_f}");
            gt_ok(_p.w == 40 && _p.h == 40 && _p.is(0, 0, #00ff00, gt_slack()) && _p.is(39, 39, #00ff00, gt_slack()), $"only the green corner {_p.at(0, 0)} {_p.at(39, 39)}");
            _p.free();
            // two pixels left and down: the grey begins exactly there
            gt_code(screen_capture_set_region(_s.cap, 598, 2, 40, 40), 0, "set_region");
            return true;
        },
        gt_wait(200),
        function(_s)
        {
            var _p = new GtPixels(screen_capture_get_surface(_s.cap)), _d = gt_slack();
            gt_ok(_p.is(1, 37, #808080, _d) && _p.is(2, 37, #00ff00, _d) && _p.is(39, 38, #808080, _d), $"moved by two pixels {_p.at(1, 37)} {_p.at(2, 37)} {_p.at(39, 38)}");
            _p.free();
            // over the edge: cut to what there is
            gt_code(screen_capture_set_region(_s.cap, -20, 380, 60, 60), 0, "set_region");
            return true;
        },
        gt_wait(200),
        function(_s)
        {
            var _f = screen_capture_get_info(_s.cap), _p = new GtPixels(screen_capture_get_surface(_s.cap));
            gt_ok(_f.x == 0 && _f.y == 380 && _f.width == 40 && _f.height == 20, $"cut to {_f.x},{_f.y} {_f.width}x{_f.height}");
            gt_ok(_p.w == 40 && _p.h == 20 && _p.is(0, 19, #0000ff, gt_slack()) && _p.is(39, 0, #0000ff, gt_slack()), "the blue corner");
            _p.free();
            gt_code(screen_capture_set_region(_s.cap, 5000, 5000, 60, 60), 0, "set_region outside");
            gt_ok(screen_capture_get_width(_s.cap) == 0 && !screen_capture_update(_s.cap), "nothing is there");
            gt_code(screen_capture_set_region(_s.cap, 0, 0, -5, 60), ScreenCaptureError.InvalidArgument, "a negative width");
            gt_code(screen_capture_set_region(_s.cap, 0, 0, 0, 0), 0, "the whole picture again");
            return true;
        },
        gt_wait(200),
        function(_s) { gt_pattern(screen_capture_get_surface(_s.cap), 0, 0, 640, 400, "the whole picture again"); screen_capture_free(_s.cap); return true; }]);
}

function gt_limit()
{
    if (!gt_can()) return undefined_wait();
    return gt_steps([
        gt_open(demo_options({ max_fps: 10 })),
        gt_until(ScreenCaptureEventType.Started),
        gt_wait(1500),
        function(_s) { gt_near(screen_capture_get_info(_s.cap).fps, 10, 1.5, "10 a second"); gt_code(screen_capture_set_max_fps(_s.cap, 25), 0, "set_max_fps"); return true; },
        gt_wait(1600),
        function(_s) { gt_near(screen_capture_get_info(_s.cap).fps, 25, 3, "25 a second"); gt_code(screen_capture_set_max_fps(_s.cap, -3), ScreenCaptureError.InvalidArgument, "-3"); gt_code(screen_capture_set_max_fps(_s.cap, 0), 0, "all"); return true; },
        gt_wait(400),
        function(_s) { _s.n = gt_counter(screen_capture_get_surface(_s.cap), 0, 0); _s.got = screen_capture_get_info(_s.cap).pictures; _s.t = get_timer(); return true; },
        gt_wait(1600),
        function(_s)
        {
            // the pattern counts what it draws. The pictures that came count, not those shown: when the window and the game both draw 60 a second,
            // a picture that comes just after the game's step is replaced before the next one, and the game shows fewer
            var _s2 = (get_timer() - _s.t) / 1000000, _f = screen_capture_get_info(_s.cap);
            var _drawn = ((gt_counter(screen_capture_get_surface(_s.cap), 0, 0) - _s.n) & 65535) / _s2, _came = (_f.pictures - _s.got) / _s2;
            gt_log($"  {round(_came)} a second came, {_f.fps} shown, the window drew {round(_drawn)}, the game {fps}");
            gt_ok(_came > 5 && _came >= 0.75 * _drawn, $"all of them: {_came} of {_drawn}");
            screen_capture_free(_s.cap);
            return true;
        }]);
}

/// How many pixels around the middle of the picture aren't the pattern's grey
function gt_not_grey(_capture)
{
    var _b = screen_capture_get_surface(_capture), _n = 0;
    if (_b == -1) { gt_log($"  no picture: state {screen_capture_get_state(_capture)}, {screen_capture_last_error()}, events {global.gt_state.events}, info {screen_capture_get_info(_capture)}"); return -1; }
    var _p = new GtPixels(_b);
    for (var _y = 180; _y < 240; _y++) for (var _x = 290; _x < 350; _x++) if (!_p.is(_x, _y, #808080, gt_slack() + 4)) _n++;
    _p.free();
    return _n;
}
/// Where the pointer is now. A person at the machine may have moved it, which says nothing about the extension
function gt_where() { return os_type == os_windows ? gt_do("where 320 200") : function(_s) { _s.answer = ["ok", "there"]; return true; }; }
function gt_seen(_s, _good, _what)
{
    if (_good || _s.answer == undefined || array_length(_s.answer) < 2 || _s.answer[1] != "moved") return gt_ok(_good, _what);
    gt_skip($"{_what} (somebody moved the mouse)");
    return false;
}
function gt_pointer()
{
    if (!gt_can()) return undefined_wait();
    if (!screen_capture_supports(ScreenCaptureFeature.PointerChoice)) { gt_skip(screen_capture_last_error()); return undefined_wait(); }
    return gt_steps([
        gt_do("show 60 90 640 400"),
        gt_do("pointer 320 200"),
        function(_s) { _s.on = _s.answer != undefined && array_length(_s.answer) > 1 && _s.answer[1] == "shown"; return true; },
        gt_open(demo_options({ pointer: true })),
        gt_until(ScreenCaptureEventType.Started),
        gt_wait(500),
        gt_where(),
        function(_s)
        {
            if (!_s.on) { gt_skip("the pointer's picture (there is no pointer on this desktop)"); screen_capture_free(_s.cap); return true; }
            var _n = gt_not_grey(_s.cap);
            gt_seen(_s, _n > 20 && _n < 1500, $"the pointer is there: {_n} pixels");
            gt_code(screen_capture_set_pointer(_s.cap, false), 0, "set_pointer");
            return true;
        },
        gt_wait(500),
        function(_s)
        {
            if (!_s.on) return true;
            gt_same(gt_not_grey(_s.cap), 0, "the pointer is gone");
            gt_code(screen_capture_set_pointer(_s.cap, true), 0, "set_pointer");
            return true;
        },
        gt_wait(500),
        gt_where(),
        function(_s) { if (_s.on) { gt_seen(_s, gt_not_grey(_s.cap) > 20, "the pointer is back"); screen_capture_free(_s.cap); } return true; },
        gt_do("pointer back"),
        gt_open(demo_options({ pointer: false })),
        gt_until(ScreenCaptureEventType.Started),
        function(_s) { screen_capture_free(_s.cap); return true; }]);
}

/// The monitor under the helper's window, and the window's place in the monitor's picture
function gt_monitor_of()
{
    var _g = global.gt_state.shown, _m = screen_capture_get_monitors();
    for (var _i = 0; _i < _m.count; _i++)
    {
        var _a = _m.monitors[_i];
        if (_g.cx >= _a.x && _g.cy >= _a.y && _g.cx + _g.cw <= _a.x + _a.width && _g.cy + _g.ch <= _a.y + _a.height) return { id: _a.id, scale: _a.scale, x: (_g.cx - _a.x) * _a.scale, y: (_g.cy - _a.y) * _a.scale, all: _a };
    }
    return undefined;
}
function gt_monitor()
{
    if (!gt_can()) return undefined_wait();
    if (!screen_capture_supports(ScreenCaptureFeature.Monitors)) { gt_skip(screen_capture_last_error()); return undefined_wait(); }
    return gt_steps([
        gt_do("show 100 120 640 400"),
        gt_do("front"),
        function(_s)
        {
            var _m = gt_monitor_of();
            _s.caps = [];
            _s.cap = 0;
            if (!gt_ok(_m != undefined, "the monitor")) return true;
            _s.m = _m;
            // only the part with the helper's window: nothing else of the desktop is ever drawn
            _s.cap = screen_capture_start_monitor(_m.id, demo_options({ pointer: false, region_x: _m.x, region_y: _m.y, region_width: 640, region_height: 400 }), gt_ear());
            _s.caps = [_s.cap];
            gt_ok(_s.cap > 0, $"start {_s.cap}");
            return true;
        },
        gt_until(ScreenCaptureEventType.Started),
        gt_wait(400),
        function(_s)
        {
            if (_s.cap <= 0) return true;
            var _f = screen_capture_get_info(_s.cap);
            gt_ok(_f.kind == ScreenCaptureKind.Monitor && _f.source_width == _s.m.all.width * _s.m.scale && _f.source_height == _s.m.all.height * _s.m.scale, $"the whole monitor is {_f.source_width}x{_f.source_height}");
            gt_pattern(screen_capture_get_surface(_s.cap), 0, 0, 640, 400, "the window on the monitor");
            _s.was = gt_counter(screen_capture_get_surface(_s.cap), 0, 0);
            return true;
        },
        gt_wait(600),
        function(_s)
        {
            if (_s.cap <= 0) return true;
            gt_ok(gt_counter(screen_capture_get_surface(_s.cap), 0, 0) > _s.was, "the picture lives");
            screen_capture_free(_s.cap);
            return true;
        }]);
}

function gt_several()
{
    if (!gt_can()) return undefined_wait();
    return gt_steps([
        gt_do("show 60 90 640 400"),
        function(_s)
        {
            var _o = gt_other();
            _s.caps = [];
            if (!gt_ok(_o != undefined, "the window")) return true;
            for (var _i = 0; _i < 8; _i++) array_push(_s.caps, screen_capture_start_window(_o.id, _i < 4 ? undefined : demo_options({ region_x: _i * 10, region_y: 0, region_width: 100, region_height: 100, max_fps: 20 }), gt_ear()));
            for (var _i = 0; _i < 8; _i++) for (var _j = 0; _j < _i; _j++) if (_s.caps[_i] == _s.caps[_j] || _s.caps[_i] <= 0) gt_ok(false, $"handles {_s.caps}");
            return true;
        },
        gt_wait(1500),
        function(_s)
        {
            for (var _i = 0; _i < array_length(_s.caps); _i++)
            {
                var _c = _s.caps[_i];
                if (_i < 4) gt_pattern(screen_capture_get_surface(_c), 0, 0, 640, 400, $"number {_i}");
                else { var _p = new GtPixels(screen_capture_get_surface(_c)); gt_ok(_p.w == 100 && _p.is(0, 0, #808080, gt_slack()), $"number {_i}: {_p.at(0, 0)}"); _p.free(); }
            }
            // ending one leaves the others alone
            for (var _i = 0; _i < array_length(_s.caps); _i += 2) { gt_code(screen_capture_free(_s.caps[_i]), 0, "free"); _s.caps[_i] = 0; }
            if (array_length(_s.caps) > 1) _s.was = gt_counter(screen_capture_get_surface(_s.caps[1]), 0, 0);
            return true;
        },
        gt_wait(400),
        function(_s)
        {
            if (array_length(_s.caps) > 1) gt_ok(gt_counter(screen_capture_get_surface(_s.caps[1]), 0, 0) > _s.was, "the others go on");
            for (var _i = 0; _i < array_length(_s.caps); _i++) if (_s.caps[_i] > 0) screen_capture_free(_s.caps[_i]);
            // starting and ending quickly, many times
            var _o = gt_other();
            if (_o != undefined) for (var _i = 0; _i < 20; _i++) { var _c = screen_capture_start_window(_o.id, undefined, gt_ear()); if (_c <= 0 || screen_capture_stop(_c) != 0) gt_ok(false, $"quickly {_i}"); }
            gt_ok(true, "20 quick ones");
            return true;
        }]);
}

function gt_single()
{
    if (!gt_can()) return undefined_wait();
    return gt_steps([
        function(_s)
        {
            var _o = gt_other();
            _s.got = [];
            var _f = method(_s, function(_a) { array_push(got, _a); });
            if (!gt_ok(_o != undefined, "the window")) return true;
            gt_ok(screen_capture_snapshot_window(_o.id, undefined, _f) > 0, "snapshot_window");
            gt_ok(screen_capture_snapshot_window(_o.id, demo_options({ region_x: 0, region_y: 0, region_width: 10, region_height: 5 }), _f) > 0, "snapshot of a part");
            var _back = screen_capture_snapshot_window(_o.id, undefined, _f);
            gt_code(screen_capture_free(_back), 0, "taken back");
            return true;
        },
        gt_wait(1500),
        function(_s)
        {
            if (!gt_ok(array_length(_s.got) == 2, $"{array_length(_s.got)} answers")) return true;
            for (var _i = 0; _i < 2; _i++)
            {
                var _a = _s.got[_i];
                gt_ok(_a.error == 0 && surface_exists(_a.surface), $"answer {_a}");
                if (_a.width == 640) gt_pattern(_a.surface, 0, 0, 640, 400, "a single picture");
                else gt_ok(_a.width == 10 && _a.height == 5 && surface_getpixel(_a.surface, 5, 2) == #ff0000 || gt_slack() > 1, "a single part");
                if (surface_exists(_a.surface)) surface_free(_a.surface);
            }
            return true;
        }]);
}

function gt_hdr()
{
    if (!gt_can()) return undefined_wait();
    if (!screen_capture_supports(ScreenCaptureFeature.Hdr)) { gt_skip(screen_capture_last_error()); return undefined_wait(); }
    return gt_steps([
        gt_open(demo_options({ hdr: true })),
        gt_until(ScreenCaptureEventType.Started),
        gt_wait(300),
        function(_s)
        {
            var _b = screen_capture_get_surface(_s.cap);
            if (!gt_ok(_b != -1 && surface_get_format(_b) == surface_rgba16float && screen_capture_get_info(_s.cap).is_hdr, "a float surface")) return true;
            var _p = new GtPixels(_b), _r = _p.at(5, 5), _g = _p.at(50, 200), _w = _p.at(60 + 15 * 16 + 8, 70);
            gt_log($"  red {_r}, grey {_g}, white {_w}");
            // linear light: the grey 128 is 0.216 of white. On an ordinary screen white is 1
            gt_ok(_r[0] > 0.9 && abs(_r[1]) < 0.02 && abs(_r[2]) < 0.02, $"red {_r}");
            gt_near(_g[0] / _w[0], 0.216, 0.01, "grey");
            _p.free();
            screen_capture_free(_s.cap);
            return true;
        }]);
}

function gt_private()
{
    if (!gt_can()) return undefined_wait();
    if (os_type == os_linux) { gt_skip("Linux has no windows that ask not to be captured"); return undefined_wait(); }
    return gt_steps([
        gt_do("show 60 90 640 400"),
        gt_do("private 1"),
        gt_wait(300),
        function(_s)
        {
            // Windows may refuse it at once, or give a capture without the window's picture
            var _o = gt_other();
            gt_forget();
            _s.cap = _o == undefined ? ScreenCaptureError.NotFound : screen_capture_start_window(_o.id, undefined, gt_ear());
            _s.caps = _s.cap > 0 ? [_s.cap] : [];
            if (_s.cap <= 0) gt_same(_s.cap, ScreenCaptureError.NotFound, "refused");
            return true;
        },
        gt_wait(1500),
        function(_s)
        {
            if (_s.cap <= 0) { gt_log("  a window that asks not to be captured is refused"); return true; }
            var _b = screen_capture_get_surface(_s.cap), _c = _b == -1 ? -1 : surface_getpixel(_b, 20, 20);
            gt_ok(_c != #ff0000, $"its picture must not be there: {_c}");
            gt_log($"  a window that asks not to be captured gives {_b == -1 ? "no picture" : $"the colour {color_get_red(_c)} {color_get_green(_c)} {color_get_blue(_c)}"}");
            screen_capture_free(_s.cap);
            return true;
        },
        gt_do("private 0")]);
}

/// GMSCREENCAPTURE_PICKER=person: a person at the computer answers the system's picker, as the helper's note window asks (macOS)
function gt_person() { return environment_get_variable("GMSCREENCAPTURE_PICKER") == "person"; }
function gt_note(_text) { return gt_person() ? gt_do(_text == "" ? "note" : $"note {_text}") : gt_wait(0); }
/// The system's own picker. The helper chooses its own window in it, where a system lets a program do that
function gt_picker()
{
    if (!global.gt_state.helper || !screen_capture_supports(ScreenCaptureFeature.Picker) || environment_get_variable("GMSCREENCAPTURE_PICKER") == "") { gt_skip("the system's picker (GMSCREENCAPTURE_PICKER isn't set)"); return undefined_wait(); }
    return gt_steps([
        gt_do("show 60 90 640 400"),
        gt_front(),
        function(_s)
        {
            _s.cap = screen_capture_start_picker(ScreenCaptureKind.Window, demo_options({ pointer: false }), gt_ear());
            _s.caps = [_s.cap];
            gt_ok(_s.cap > 0, $"start {_s.cap}");
            gt_same(screen_capture_get_state(_s.cap), ScreenCaptureState.Starting, "state");
            gt_code(screen_capture_start_picker(0, undefined, gt_ear()), ScreenCaptureError.Busy, "a second picker");
            return true;
        },
        gt_wait(1500),
        gt_person() ? gt_note("macOS now shows its list of windows to share. Please click the grey window GMScreenCapture pattern (and Share, if asked).") : gt_do("pick"),
        function(_s)
        {
            var _done = gt_heard(ScreenCaptureEventType.Started) != undefined || gt_heard(ScreenCaptureEventType.Failed) != undefined || _s.ms > (gt_person() ? 120000 : 8000);
            if (_done && gt_person()) gt_log($"  first picker after {round(_s.ms)} ms: state {screen_capture_get_state(_s.cap)}, events {global.gt_state.events}");
            return _done;
        },
        gt_note(""),
        gt_wait(500),
        function(_s)
        {
            if (gt_ok(gt_heard(ScreenCaptureEventType.Started) != undefined, "Started")) gt_pattern(screen_capture_get_surface(_s.cap), 0, 0, 640, 400, "what was picked");
            screen_capture_free(_s.cap);
            gt_forget();
            return true;
        },
        gt_front(),
        function(_s)
        {
            _s.cap = screen_capture_start_picker(0, undefined, gt_ear());
            _s.caps = [];
            gt_ok(_s.cap > 0, "once more");
            return true;
        },
        gt_wait(1500),
        gt_person() ? gt_note("Thank you. Now please press Esc, to close the list without choosing anything.") : gt_do("cancel"),
        function(_s)
        {
            var _done = gt_heard(ScreenCaptureEventType.Failed) != undefined || gt_heard(ScreenCaptureEventType.Started) != undefined || _s.ms > (gt_person() ? 120000 : 8000);
            if (_done && gt_person()) gt_log($"  second picker after {round(_s.ms)} ms: state {screen_capture_get_state(_s.cap)}, events {global.gt_state.events}");
            return _done;
        },
        gt_note(""),
        function(_s)
        {
            var _e = gt_heard(ScreenCaptureEventType.Failed);
            gt_ok(_e != undefined && _e.error == ScreenCaptureError.Cancelled, $"cancelled {_e}");
            gt_same(screen_capture_get_state(_s.cap), ScreenCaptureState.Ended, "state");
            screen_capture_free(_s.cap);
            return true;
        },
        function(_s)
        {
            if (environment_get_variable("GMSCREENCAPTURE_PICKER") != "fake") { _s.cap = 0; return true; }
            gt_forget();
            _s.cap = screen_capture_start_picker(0, undefined, gt_ear());
            return _s.cap > 0;
        },
        gt_wait(1000),
        function(_s) { if (_s.cap > 0) gt_ask("pick"); return true; },
        function(_s) { return _s.cap == 0 || gt_heard(ScreenCaptureEventType.Started) != undefined || _s.ms > 8000; },
        gt_wait(500),
        function(_s) { if (_s.cap > 0) gt_ask("hangup"); return true; },
        function(_s) { return _s.cap == 0 || gt_heard(ScreenCaptureEventType.Ended) != undefined || _s.ms > 8000; },
        function(_s)
        {
            if (_s.cap == 0) return true;
            gt_ok(gt_heard(ScreenCaptureEventType.Ended) != undefined, "ended from the desktop");
            gt_ok(screen_capture_get_surface(_s.cap) != -1, "the last picture stays");
            screen_capture_free(_s.cap);
            // stopped while the question is open: nothing is told any more
            gt_forget();
            _s.cap = screen_capture_start_picker(0, undefined, gt_ear());
            gt_code(screen_capture_stop(_s.cap), 0, "stop while the picker is open");
            return true;
        },
        gt_wait(500),
        function(_s) { if (_s.cap != 0) gt_same(array_length(global.gt_state.events), 0, "events after stop"); return true; }]);
}

/// Time per picture with the graphics card's work in it: many draws, then one pixel read back, which waits for all of them
function gt_price(_capture)
{
    var _s = screen_capture_get_surface(_capture), _best = [infinity, infinity], _n = 60;
    if (_s == -1) return -1;
    for (var _round = 0; _round < 6; _round++)
    {
        var _with = _round mod 2, _t = get_timer();
        for (var _i = 0; _i < (_with ? _n : 0); _i++) { surface_set_target(_s); __screen_capture_draw_target(_capture, 0); surface_reset_target(); }
        surface_getpixel(_s, 0, 0);
        _best[_with] = min(_best[_with], get_timer() - _t);
    }
    return (_best[1] - _best[0]) / _n / 1000;
}
function gt_cost()
{
    if (!gt_can()) return undefined_wait();
    var _steps = [gt_do("show 60 90 1280 720"), gt_open(demo_options({ pointer: false })), gt_until(ScreenCaptureEventType.Started), gt_wait(2500), gt_bill];
    if (screen_capture_supports(ScreenCaptureFeature.Monitors))
    {
        // the helper's window covers the whole monitor, so this is a picture of the pattern and of nothing else
        array_push(_steps, gt_do("fill"), gt_do("front"), gt_wait(500),
            function(_s)
            {
                var _g = global.gt_state.shown, _m = gt_monitor_of();
                _s.cap = 0;
                _s.caps = [];
                if (_m == undefined || _g.cw < _m.all.width || _g.ch < _m.all.height) { gt_skip("a whole monitor: the pattern doesn't cover it"); return true; }
                _s.cap = screen_capture_start_monitor(_m.id, demo_options({ pointer: false }), gt_ear());
                _s.caps = [_s.cap];
                return true;
            }, gt_wait(3000), gt_bill);
    }
    array_push(_steps, gt_do("show 60 90 640 400"));
    return gt_steps(_steps);
}
function gt_bill(_s)
{
    if (_s.cap <= 0) return true;
    var _f = screen_capture_get_info(_s.cap), _p = gt_price(_s.cap);
    gt_ok(_f.fps > 0 && _f.game_ms >= 0 && _f.game_ms < 50, $"{_f.fps} a second, {_f.game_ms} ms");
    gt_log($"  {_f.kind == ScreenCaptureKind.Monitor ? "monitor" : "window"} {_f.width}x{_f.height}: {_f.fps} a second, game's thread {string_format(_f.game_ms, 1, 3)} ms, own thread {string_format(_f.thread_ms, 1, 3)} ms, drawing with the graphics card's work {string_format(_p, 1, 3)} ms, gpu {_f.is_gpu}, game at {round(fps)} fps");
    screen_capture_free(_s.cap);
    return true;
}

// ------------------------------------------------------------------------------------------------ browsers

/// tools/web/gsc_cdp.mjs presses a key when it reads "press", and the browser picks the tab with the pattern by itself
function gt_press(_run) { return method({ run: _run, asked: false }, function(_s)
{
    if (!asked) { asked = true; show_debug_message("GSC: press "); }
    if (!keyboard_check_pressed(vk_anykey) && !mouse_check_button_pressed(mb_left)) { if (_s.ms < 10000) return false; gt_ok(false, "no key was pressed"); _s.cap = 0; return true; }
    run(_s);
    return true;
}); }
function gt_web()
{
    return gt_steps([
        gt_press(function(_s)
        {
            _s.cap = screen_capture_start_picker(ScreenCaptureKind.Tab, undefined, gt_ear());
            _s.caps = [_s.cap];
            gt_ok(_s.cap > 0, $"start {_s.cap}");
            gt_code(screen_capture_start_picker(0, undefined, gt_ear()), ScreenCaptureError.Busy, "a second picker");
        }),
        gt_until(ScreenCaptureEventType.Started, 10000),
        gt_wait(1500),
        function(_s)
        {
            if (!gt_ok(gt_heard(ScreenCaptureEventType.Started) != undefined, $"Started {global.gt_state.events}")) return true;
            var _f = screen_capture_get_info(_s.cap);
            gt_log($"  {_f.width}x{_f.height}, kind {_f.kind}, {_f.fps} a second, game {string_format(_f.game_ms, 1, 3)} ms");
            gt_same(_f.kind, ScreenCaptureKind.Tab, "kind");
            gt_pattern(screen_capture_get_surface(_s.cap), 0, 0, _f.width, _f.height, "the tab");
            _s.was = gt_counter(screen_capture_get_surface(_s.cap), 0, 0);
            return true;
        },
        gt_wait(600),
        function(_s)
        {
            gt_ok(gt_counter(screen_capture_get_surface(_s.cap), 0, 0) > _s.was, "the picture lives");
            gt_code(screen_capture_set_region(_s.cap, 0, 0, 60, 50), 0, "set_region");
            return true;
        },
        gt_wait(400),
        function(_s)
        {
            var _b = screen_capture_get_surface(_s.cap), _p = new GtPixels(_b);
            gt_ok(_p.w == 60 && _p.h == 50 && _p.is(5, 5, #ff0000, gt_slack()) && _p.is(50, 45, #808080, gt_slack()) && _p.is(5, 45, #808080, gt_slack()), $"a part {_p.w}x{_p.h} {_p.at(5, 5)} {_p.at(50, 45)}");
            _p.free();
            gt_code(screen_capture_set_region(_s.cap, 0, 0, 0, 0), 0, "all of it");
            gt_code(screen_capture_set_max_fps(_s.cap, 5), 0, "set_max_fps");
            return true;
        },
        gt_wait(1600),
        function(_s)
        {
            gt_near(screen_capture_get_info(_s.cap).fps, 5, 1.5, "5 a second");
            gt_code(screen_capture_free(_s.cap), 0, "free");
            gt_same(screen_capture_get_state(_s.cap), ScreenCaptureState.Closed, "closed");
            return true;
        }]);
}
function gt_web_shot()
{
    return gt_steps([
        gt_press(function(_s) { _s.got = undefined; gt_ok(screen_capture_snapshot_picker(0, undefined, method(_s, function(_a) { got = _a; })) > 0, "snapshot_picker"); }),
        function(_s) { return _s.got != undefined || _s.ms > 8000; },
        function(_s)
        {
            if (!gt_ok(_s.got != undefined && _s.got.error == 0, $"answer {_s.got}")) return true;
            gt_pattern(_s.got.surface, 0, 0, _s.got.width, _s.got.height, "a single picture");
            surface_free(_s.got.surface);
            return true;
        }]);
}
function gt_web_end()
{
    return gt_steps([
        gt_press(function(_s) { _s.cap = screen_capture_start_picker(0, undefined, gt_ear()); _s.caps = [_s.cap]; }),
        gt_until(ScreenCaptureEventType.Started, 8000),
        gt_wait(500),
        function(_s) { show_debug_message("GSC: close the tab "); return true; },
        gt_until(ScreenCaptureEventType.Ended, 8000),
        function(_s)
        {
            gt_ok(gt_heard(ScreenCaptureEventType.Ended) != undefined, "Ended");
            gt_same(screen_capture_get_state(_s.cap), ScreenCaptureState.Ended, "state");
            gt_ok(screen_capture_get_surface(_s.cap) != -1, "the last picture stays");
            screen_capture_free(_s.cap);
            return true;
        }]);
}

// ------------------------------------------------------------------------------------------------ the end

function gt_end()
{
    global.gt_state.paint = false;
    screen_capture_shutdown();
    gt_ok(screen_capture_is_supported(), "after shutdown");
    gt_same(screen_capture_get_state(1), ScreenCaptureState.Closed, "every capture is closed");
    if (!screen_capture_supports(ScreenCaptureFeature.Windows)) return undefined_wait();
    // and the next one starts
    return gt_steps([
        function(_s)
        {
            gt_forget();
            var _w = screen_capture_get_windows(true);
            _s.cap = 0;
            for (var _i = 0; _i < _w.count; _i++) if (_w.windows[_i].is_own && _s.cap == 0) _s.cap = screen_capture_start_window(_w.windows[_i].id, undefined, gt_ear());
            _s.caps = [_s.cap];
            gt_ok(_s.cap > 0, $"a capture after the shutdown: {_s.cap}");
            return true;
        },
        function(_s)
        {
            if (_s.cap <= 0) return true;
            var _there = gt_heard(ScreenCaptureEventType.Started) != undefined;
            if (!_there && _s.ms < 5000) return false;
            if (!_there && os_type == os_macosx) gt_skip("a picture after the shutdown (a Mac with a locked screen)"); else gt_ok(_there, "a picture after the shutdown");
            screen_capture_free(_s.cap);
            return true;
        }]);
}
