// The demo's pages. obj_gsc_app shows one at a time.
//   DemoLive     every monitor and window in a list, the one you pick live, and the options
//   DemoLens     a screen magnifier that follows the mouse, with the colour under it
//   DemoWall     a wall of televisions, each with another window: several captures at once
// While the autotest takes its pictures, the pages only show the windows of this game and of the test pattern, never anybody's desktop.

#macro DEMO_W 1280
#macro DEMO_H 720
#macro DEMO_AUTOTEST false // the build scripts turn it on for phones, which have no environment variables
#macro DEMO_BACK #101821
#macro DEMO_PANEL #1f2833
#macro DEMO_TEXT #dce6f0
#macro DEMO_SOFT #8fa3b8
#macro DEMO_HOT #ffd166
#macro DEMO_GOOD #81c995
#macro DEMO_BAD #e07a5f
#macro PATTERN_TITLE "GMScreenCapture pattern" // the window of the helper programs in tools/

function demo_text(_x, _y, _text, _color = DEMO_TEXT, _scale = 1, _align = fa_left)
{
    draw_set_halign(_align);
    draw_text_transformed_color(_x, _y, _text, _scale, _scale, 0, _color, _color, _color, _color, 1);
    draw_set_halign(fa_left);
}
function demo_box(_x, _y, _w, _h, _color)
{
    draw_set_color(_color);
    draw_roundrect_ext(_x, _y, _x + _w, _y + _h, 14, 14, false);
    draw_set_color(c_white);
}
/// Exactly these pixels in this colour
function demo_rect(_x, _y, _w, _h, _color)
{
    var _a = draw_get_alpha();
    draw_primitive_begin(pr_trianglestrip);
    draw_vertex_color(_x, _y, _color, _a);
    draw_vertex_color(_x + _w, _y, _color, _a);
    draw_vertex_color(_x, _y + _h, _color, _a);
    draw_vertex_color(_x + _w, _y + _h, _color, _a);
    draw_primitive_end();
}
/// A button on the screen: true when it was clicked just now
function demo_click(_x, _y, _w, _h, _text, _on = true, _lit = false)
{
    var _over = _on && point_in_rectangle(device_mouse_x_to_gui(0), device_mouse_y_to_gui(0), _x, _y, _x + _w, _y + _h);
    demo_box(_x, _y, _w, _h, _over ? #3f5f80 : (_lit ? #2f6f8f : #2b3b4d));
    demo_text(_x + _w / 2, _y + _h / 2 - 10, _text, _on ? DEMO_TEXT : #566577, 1.2, fa_center);
    return _over && mouse_check_button_pressed(mb_left);
}
function demo_short(_text, _letters) { return string_length(_text) > _letters ? string_copy(_text, 1, _letters - 1) + "..." : _text; }

/// What can be captured by id: { name, id, is_monitor, x, y, width, height }. While pictures are taken: only this repo's own windows
function demo_sources()
{
    var _out = [];
    if (!global.demo_auto && screen_capture_supports(ScreenCaptureFeature.Monitors))
    {
        var _m = screen_capture_get_monitors();
        for (var _i = 0; _i < _m.count; _i++) { var _a = _m.monitors[_i]; array_push(_out, { name: $"Monitor {_i + 1}: {_a.name}", id: _a.id, is_monitor: true, x: _a.x, y: _a.y, width: _a.width, height: _a.height }); }
    }
    if (screen_capture_supports(ScreenCaptureFeature.Windows))
    {
        var _w = screen_capture_get_windows(true);
        for (var _i = 0; _i < _w.count; _i++)
        {
            var _b = _w.windows[_i];
            if (global.demo_auto && !_b.is_own && _b.title != PATTERN_TITLE) continue;
            var _name = _b.title != "" ? _b.title : _b.app;
            array_push(_out, { name: _name != "" ? _name : "(no title)", id: _b.id, is_monitor: false, x: _b.x, y: _b.y, width: _b.width, height: _b.height });
        }
    }
    return _out;
}
function demo_start(_source, _options, _callback)
{
    return _source.is_monitor ? screen_capture_start_monitor(_source.id, _options, _callback) : screen_capture_start_window(_source.id, _options, _callback);
}

/// The test pattern, drawn by this game: the same one the helper programs show (tools/windows/gsc_helper.ps1 and others)
function demo_pattern(_x, _y, _w, _h, _count)
{
    static _swatches = [ #c86432, #0a141e, #faf0e6, #8000ff, #008080, #ff8000, #404040, #010203];
    demo_rect(_x, _y, _w, _h, #808080);
    demo_rect(_x, _y, 40, 40, #ff0000);
    demo_rect(_x + _w - 40, _y, 40, 40, #00ff00);
    demo_rect(_x, _y + _h - 40, 40, 40, #0000ff);
    demo_rect(_x + _w - 40, _y + _h - 40, 40, 40, #ffff00);
    for (var _i = 0; _i < 16; _i++) demo_rect(_x + 60 + _i * 16, _y + 60, 16, 20, make_color_rgb(_i * 17, _i * 17, _i * 17));
    for (var _i = 0; _i < 8; _i++) demo_rect(_x + 60 + _i * 16, _y + 90, 16, 20, _swatches[_i]);
    for (var _i = 0; _i < 64; _i++) demo_rect(_x + 60 + _i, _y + 120, 1, 20, _i mod 2 == 0 ? #ffffff : #000000);
    for (var _i = 0; _i < 16; _i++) demo_rect(_x + 60 + _i * 12, _y + 150, 12, 16, (_count >> _i) & 1 ? #ffffff : #000000);
}

// ------------------------------------------------------------------------------------------------ Live

function DemoLive() constructor
{
    list = [];
    age = 999;
    top = 0;
    cap = 0;
    chosen = -1;
    limit = 0;
    pointer = true;
    note = "";
    photo = -1;
    heard = method(self, function(_e)
    {
        static _words = ["started", "has another size now", "is minimised", "is back", "is over", "failed"];
        note = $"The capture {_words[_e.type]}. {_e.message}";
    });
    static options = function() { return demo_options({ max_fps: limit, pointer: pointer }); };
    static show = function(_handle)
    {
        if (cap > 0) screen_capture_free(cap);
        cap = 0;
        note = _handle > 0 ? "" : $"It can't be shown: {screen_capture_last_error()}";
        if (_handle > 0) cap = _handle;
    };
    static show_source = function(_i)   // not "choose": that is a function of GameMaker, and would be called instead
    {
        chosen = list[_i].id;
        show(demo_start(list[_i], options(), heard));
    };
    static pick = function() { chosen = -1; show(screen_capture_start_picker(0, options(), heard)); };
    static shoot = function()
    {
        if (cap <= 0 || screen_capture_get_surface(cap) == -1) return;
        if (surface_exists(photo)) surface_free(photo);
        var _s = screen_capture_get_surface(cap);
        photo = surface_create(surface_get_width(_s), surface_get_height(_s));
        surface_copy(photo, 0, 0, _s);
    };
    static step = function()
    {
        if (++age > 60)
        {
            age = 0;
            list = demo_sources();
            if (global.demo_auto && cap == 0) for (var _i = 0; _i < array_length(list); _i++) if (list[_i].name == PATTERN_TITLE) show_source(_i);
        }
        top = clamp(top + (mouse_wheel_down() - mouse_wheel_up()), 0, max(0, array_length(list) - 12));
        if (cap > 0) screen_capture_update(cap);
    };
    static draw = function()
    {
        var _has = screen_capture_supports(ScreenCaptureFeature.Windows);
        demo_text(24, 72, _has ? "Monitors and windows" : "This system only lets the player pick", DEMO_HOT, 1.3);
        for (var _i = top; _i < min(array_length(list), top + 12); _i++) if (demo_click(20, 100 + (_i - top) * 38, 300, 34, demo_short(list[_i].name, 30), true, list[_i].id == chosen)) show_source(_i);
        if (demo_click(20, 570, 300, 44, "Let the player pick", screen_capture_supports(ScreenCaptureFeature.Picker))) pick();
        demo_box(340, 68, 920, 520, #05090d);
        if (cap <= 0 || !screen_capture_draw(cap, 344, 72, 912, 512)) demo_text(800, 310, cap > 0 ? "Waiting for the first picture" : "Pick something on the left", DEMO_SOFT, 1.6, fa_center);
        if (surface_exists(photo)) { draw_surface_stretched(photo, 1060, 420, 190, 190 * surface_get_height(photo) / surface_get_width(photo)); demo_text(1060, 400, "Your picture", DEMO_HOT); }
        if (demo_click(340, 600, 190, 40, pointer ? "Pointer: shown" : "Pointer: hidden", screen_capture_supports(ScreenCaptureFeature.PointerChoice)))
        {
            pointer = !pointer;
            if (cap > 0 && screen_capture_set_pointer(cap, pointer) != 0) note = screen_capture_last_error();
        }
        if (demo_click(540, 600, 190, 40, limit == 0 ? "Pictures: all" : $"Pictures: {limit} a second")) { limit = limit == 0 ? 30 : (limit == 30 ? 5 : 0); if (cap > 0) screen_capture_set_max_fps(cap, limit); }
        if (demo_click(740, 600, 190, 40, "Take a picture", cap > 0)) shoot();
        if (demo_click(940, 600, 190, 40, "Stop", cap > 0)) { screen_capture_free(cap); cap = 0; chosen = -1; note = "Stopped"; }
        if (cap > 0)
        {
            var _f = screen_capture_get_info(cap);
            demo_text(344, 652, $"{_f.width} x {_f.height} pixels, {_f.fps} pictures a second, {string_format(_f.game_ms, 1, 2)} ms each{_f.is_gpu ? ", on the graphics card" : ""}", DEMO_SOFT, 1.2);
        }
        demo_text(344, 680, note, DEMO_HOT, 1.2);
    };
    static clean = function()
    {
        if (cap > 0) screen_capture_free(cap);
        if (surface_exists(photo)) surface_free(photo);
        cap = 0;
    };
}

// ------------------------------------------------------------------------------------------------ Lens

function DemoLens() constructor
{
    cap = 0;
    on = undefined;
    zoom = 8;
    color = 0;
    cx = 0;
    cy = 0;
    /// The middle of the lens in desktop pixels. While pictures are taken: a place on the test pattern
    static place = function()
    {
        cx = display_mouse_get_x();
        cy = display_mouse_get_y();
        if (!global.demo_auto) return;
        var _l = demo_sources();
        for (var _i = 0; _i < array_length(_l); _i++) if (_l[_i].name == PATTERN_TITLE) { on = _l[_i]; cx = on.x + 110; cy = on.y + 120; }
    };
    static step = function()
    {
        place();
        zoom = clamp(zoom + (mouse_wheel_up() - mouse_wheel_down()), 2, 24);
        if (!global.demo_auto)
        {
            var _m = screen_capture_get_monitors(), _is = undefined;
            for (var _i = 0; _i < _m.count; _i++) { var _a = _m.monitors[_i]; if (cx >= _a.x && cy >= _a.y && cx < _a.x + _a.width && cy < _a.y + _a.height) _is = _a; }
            if (_is != undefined && (on == undefined || on.id != _is.id)) { clean(); on = _is; on.is_monitor = true; }
        }
        if (on == undefined) return;
        var _k = on[$ "scale"] ?? 1, _w = ceil(800 / zoom), _h = ceil(480 / zoom), _x = floor((cx - on.x) * _k - _w / 2), _y = floor((cy - on.y) * _k - _h / 2);
        if (cap == 0) cap = demo_start(on, demo_options({ pointer: false, region_x: _x, region_y: _y, region_width: _w, region_height: _h }), function() {});
        if (cap <= 0) return;
        screen_capture_set_region(cap, _x, _y, _w, _h);
        if (screen_capture_update(cap)) { var _s = screen_capture_get_surface(cap); color = surface_getpixel(_s, surface_get_width(_s) div 2, surface_get_height(_s) div 2); }
    };
    static draw = function()
    {
        demo_text(DEMO_W / 2, 72, "Move the mouse anywhere on the desktop. The wheel zooms.", DEMO_HOT, 1.4, fa_center);
        demo_box(232, 108, 816, 496, #05090d);
        var _s = cap > 0 ? screen_capture_get_surface(cap) : -1;
        if (_s == -1) demo_text(640, 340, cap < 0 || !screen_capture_supports(ScreenCaptureFeature.Monitors) ? "This system has no capture of a monitor by itself" : "Waiting for the first picture", DEMO_SOFT, 1.6, fa_center);
        else
        {
            var _f = gpu_get_texfilter();
            gpu_set_texfilter(false);
            draw_surface_stretched(_s, 240, 116, 800, 480);
            gpu_set_texfilter(_f);
            demo_rect(639, 330, 2, 52, #ff3b6b);
            demo_rect(614, 355, 52, 2, #ff3b6b);
        }
        demo_box(232, 618, 60, 60, color);
        demo_text(310, 636, $"red {color_get_red(color)}, green {color_get_green(color)}, blue {color_get_blue(color)}", DEMO_TEXT, 1.4);
        demo_text(1040, 636, $"{zoom} times bigger", DEMO_TEXT, 1.4, fa_right);
    };
    static clean = function() { if (cap > 0) screen_capture_free(cap); cap = 0; on = undefined; };
}

// ------------------------------------------------------------------------------------------------ Wall

function DemoWall() constructor
{
    sets = [];
    for (var _i = 0; _i < 6; _i++) array_push(sets, { cap: 0, at: -1, x: 60 + (_i mod 3) * 395, y: 90 + (_i div 3) * 300 });
    time = 0;
    static turn_on = function(_t, _i)
    {
        if (_t.cap > 0) screen_capture_free(_t.cap);
        _t.cap = 0;
        _t.at = _i;
        if (!screen_capture_supports(ScreenCaptureFeature.Windows)) { _t.cap = screen_capture_start_picker(0, demo_options({ max_fps: 15 }), function() {}); return; }
        var _l = demo_sources();
        if (array_length(_l) == 0) return;
        var _s = _l[_i mod array_length(_l)], _o = demo_options({ max_fps: 15 });
        // two televisions with the same window show different parts of it
        if (global.demo_auto && _i >= 2) { _o.region_x = 40 * (_i - 2); _o.region_y = 40; _o.region_width = 320; _o.region_height = 200; }
        _t.cap = demo_start(_s, _o, function() {});
    };
    static step = function()
    {
        time++;
        // one after the other
        if (time mod 12 == 0 && time <= 72 && screen_capture_supports(ScreenCaptureFeature.Windows)) turn_on(sets[time div 12 - 1], time div 12 - 1);
        for (var _i = 0; _i < 6; _i++) if (sets[_i].cap > 0) screen_capture_update(sets[_i].cap);
    };
    static draw = function()
    {
        for (var _i = 0; _i < 6; _i++)
        {
            var _t = sets[_i];
            demo_box(_t.x, _t.y, 370, 270, #5a3b28);
            demo_box(_t.x + 12, _t.y + 12, 286, 236, #05090d);
            var _live = _t.cap > 0 && screen_capture_draw(_t.cap, _t.x + 20, _t.y + 20, 270, 220, ScreenCaptureFit.Cover);
            if (!_live) demo_text(_t.x + 155, _t.y + 115, "click", DEMO_SOFT, 1.4, fa_center);
            else for (var _y = 0; _y < 220; _y += 4) { draw_set_alpha(0.18); demo_rect(_t.x + 20, _t.y + 20 + _y, 270, 2, c_black); draw_set_alpha(1); }
            draw_set_color(#c9a26b);
            draw_circle(_t.x + 334, _t.y + 60, 18, false);
            draw_circle(_t.x + 334, _t.y + 120, 18, false);
            draw_set_color(_live ? #ff5a3c : #3a2a20);
            draw_circle(_t.x + 334, _t.y + 220, 6, false);
            draw_set_color(c_white);
            if (mouse_check_button_pressed(mb_left) && point_in_rectangle(device_mouse_x_to_gui(0), device_mouse_y_to_gui(0), _t.x, _t.y, _t.x + 370, _t.y + 270)) turn_on(_t, _t.at + 1);
        }
        demo_text(DEMO_W / 2, 684, "Click a television for its next channel", DEMO_HOT, 1.3, fa_center);
    };
    static clean = function() { for (var _i = 0; _i < 6; _i++) if (sets[_i].cap > 0) screen_capture_free(sets[_i].cap); sets = []; };
}

/// @desc The options from a plain struct with only those that matter
function demo_options(_given)
{
    var _o = new ScreenCaptureOptions(), _names = variable_struct_get_names(_given);
    for (var _i = 0; _i < array_length(_names); _i++) _o[$ _names[_i]] = _given[$ _names[_i]];
    return _o;
}
