/// GMScreenCapture_Tools: a running capture as a surface of the game, and single pictures.
///
///     cap = screen_capture_start_window(id, undefined, function(_event) { });   // Create (id: from screen_capture_get_windows)
///     screen_capture_update(cap);                                               // Step
///     screen_capture_draw(cap, 0, 0, 640, 360);                                 // Draw
///     screen_capture_free(cap);                                                 // Clean Up
///
/// Nothing is drawn or copied while there is no new picture.

/// How screen_capture_draw fits the picture into the rectangle
enum ScreenCaptureFit
{
    Contain,     // all of it, with empty borders when the shapes differ
    Cover,       // fills the rectangle, the sides that don't fit are cut off
    Stretch      // fills it exactly, distorted
}

/// @ignore Everything this script remembers: the surfaces of the captures
function __screen_capture_views()
{
    static _views = {};
    return _views;
}

/// @ignore
function __screen_capture_view(_capture)
{
    var _views = __screen_capture_views();
    var _v = _views[$ string(_capture)];
    if (!is_undefined(_v) || screen_capture_get_state(_capture) == ScreenCaptureState.Closed) return _v;
    // clean up after captures that were ended with screen_capture_stop
    var _names = variable_struct_get_names(_views);
    for (var _i = 0; _i < array_length(_names); _i++)
    {
        if (screen_capture_get_state(real(_names[_i])) != ScreenCaptureState.Closed) continue;
        if (surface_exists(_views[$ _names[_i]].surface)) surface_free(_views[$ _names[_i]].surface);
        variable_struct_remove(_views, _names[_i]);
    }
    _v = { surface: -1, web_known: false };
    _views[$ string(_capture)] = _v;
    return _v;
}

/// @ignore Windows: tells the extension which graphics device the game draws with. True once it knows
function __screen_capture_graphics()
{
    static _done = os_type != os_windows || os_browser != browser_not_a_browser;
    if (_done) return true;
    var _info = os_get_info();
    if (!ds_exists(_info, ds_type_map)) return false;
    var _device = _info[? "video_d3d11_device"], _context = _info[? "video_d3d11_context"];
    // int64 first: real() refuses a pointer
    if (!is_undefined(_device) && !is_undefined(_context)) _done = __screen_capture_set_graphics(real(int64(_device)), real(int64(_context))) == 0;
    ds_map_destroy(_info);
    return _done;
}
// A capture can be started from the first Create event on
gml_pragma("global", "__screen_capture_graphics()");

/// Takes the newest picture, if there is a new one. Call it once a step.
/// @param {Real} capture  the handle of a start function
/// @returns {Bool} true: the surface has changed
function screen_capture_update(_capture)
{
    if (!__screen_capture_graphics()) return false;
    var _v = __screen_capture_view(_capture);
    if (is_undefined(_v)) return false;
    var _there = surface_exists(_v.surface);   // a minimised game can lose its surfaces
    if (__screen_capture_poll(_capture, !_there) <= 0) return false;
    var _w = screen_capture_get_width(_capture), _h = screen_capture_get_height(_capture);
    if (_w < 1 || _h < 1) return false;
    var _format = __screen_capture_is_hdr(_capture) == 1 && surface_format_is_supported(surface_rgba16float) ? surface_rgba16float : surface_rgba8unorm;
    if (_there && (surface_get_width(_v.surface) != _w || surface_get_height(_v.surface) != _h || surface_get_format(_v.surface) != _format))
    {
        surface_free(_v.surface);
        _there = false;
    }
    if (!_there)
    {
        var _depth = surface_get_depth_disable();
        surface_depth_disable(true);   // a picture needs no depth buffer: half the memory
        _v.surface = surface_create(_w, _h, _format);
        surface_depth_disable(_depth);
        _v.web_known = false;
        if (!surface_exists(_v.surface)) return false;
    }
    if (os_browser != browser_not_a_browser)
    {
        if (_v.web_known && __screen_capture_draw_target(_capture, 1) == 0) return true;
        // Shows GMScreenCapture.js which surface it is. The runner only queues surface_set_target; freeing a surface makes it
        // carry the queue out
        var _flush = surface_create(1, 1);
        surface_set_target(_v.surface);
        surface_free(_flush);
        _v.web_known = __screen_capture_draw_target(_capture, 0) == 0;
        surface_reset_target();
        return _v.web_known;
    }
    surface_set_target(_v.surface);
    var _r = __screen_capture_draw_target(_capture, 0);
    surface_reset_target();
    return _r == 0;
}

/// The surface with the newest picture that screen_capture_update took, in its real size. Don't free it, and ask for it again each
/// time: it changes with the size of the window.
/// @param {Real} capture
/// @returns {Id.Surface} -1: there is no picture yet
function screen_capture_get_surface(_capture)
{
    var _v = __screen_capture_view(_capture);
    if (is_undefined(_v)) return -1;
    if (!surface_exists(_v.surface)) screen_capture_update(_capture);
    return surface_exists(_v.surface) ? _v.surface : -1;
}

/// The same picture as a texture, for draw_primitive_begin_texture and vertex_submit. Good for this frame
/// @param {Real} capture
/// @returns {Pointer.Texture} -1: there is no picture yet
function screen_capture_get_texture(_capture)
{
    var _s = screen_capture_get_surface(_capture);
    return _s == -1 ? -1 : surface_get_texture(_s);
}

/// Draws the picture into a rectangle
/// @param {Real} capture
/// @param {Real} x
/// @param {Real} y
/// @param {Real} w
/// @param {Real} h
/// @param {Real} [fit]  a ScreenCaptureFit, Contain by default
/// @param {Real} [alpha]
/// @returns {Bool} false: there is no picture yet
function screen_capture_draw(_capture, _x, _y, _w, _h, _fit = ScreenCaptureFit.Contain, _alpha = 1)
{
    var _s = screen_capture_get_surface(_capture);
    if (_s == -1 || _w <= 0 || _h <= 0) return false;
    var _pw = surface_get_width(_s), _ph = surface_get_height(_s);
    var _sx = _w / _pw, _sy = _h / _ph, _left = 0, _top = 0, _cw = _pw, _ch = _ph;
    if (_fit == ScreenCaptureFit.Contain)
    {
        _sx = min(_sx, _sy);
        _sy = _sx;
        _x += (_w - _pw * _sx) / 2;
        _y += (_h - _ph * _sy) / 2;
    }
    else if (_fit == ScreenCaptureFit.Cover)
    {
        _sx = max(_sx, _sy);
        _sy = _sx;
        _cw = _w / _sx;
        _ch = _h / _sy;
        _left = (_pw - _cw) / 2;
        _top = (_ph - _ch) / 2;
    }
    draw_surface_part_ext(_s, _left, _top, _cw, _ch, _x, _y, _sx, _sy, c_white, _alpha);
    return true;
}

/// Ends a capture and frees its surface
/// @param {Real} capture
/// @returns {Real} a ScreenCaptureError
function screen_capture_free(_capture)
{
    var _views = __screen_capture_views(), _v = _views[$ string(_capture)];
    if (!is_undefined(_v))
    {
        if (surface_exists(_v.surface)) surface_free(_v.surface);
        variable_struct_remove(_views, string(_capture));
    }
    return screen_capture_stop(_capture);
}

// ------------------------------------------------------------------------------------------------ single pictures

/// One picture of a monitor. The callback gets a struct { error, message, surface, width, height }, once. The surface is yours: free it
/// when you are done with it. error is a ScreenCaptureError; when it isn't 0, surface is -1.
/// @param {Real} id  from screen_capture_get_monitors
/// @param {Struct.ScreenCaptureOptions} options  or undefined
/// @param {Function} callback
/// @returns {Real} a handle (screen_capture_free takes the question back), or a ScreenCaptureError and no callback
function screen_capture_snapshot_monitor(_id, _options, _callback)
{
    var _shot = new __ScreenCaptureShot(_callback);
    return _shot.start(screen_capture_start_monitor(_id, _options, _shot.event));
}

/// One picture of a window: see screen_capture_snapshot_monitor
/// @param {Real} id  from screen_capture_get_windows
/// @param {Struct.ScreenCaptureOptions} options  or undefined
/// @param {Function} callback
/// @returns {Real}
function screen_capture_snapshot_window(_id, _options, _callback)
{
    var _shot = new __ScreenCaptureShot(_callback);
    return _shot.start(screen_capture_start_window(_id, _options, _shot.event));
}

/// One picture of what the player picks: see screen_capture_snapshot_monitor and screen_capture_start_picker
/// @param {Real} kinds
/// @param {Struct.ScreenCaptureOptions} options  or undefined
/// @param {Function} callback
/// @returns {Real}
function screen_capture_snapshot_picker(_kinds, _options, _callback)
{
    var _shot = new __ScreenCaptureShot(_callback);
    return _shot.start(screen_capture_start_picker(_kinds, _options, _shot.event));
}

/// @ignore
function __ScreenCaptureShot(_callback) constructor
{
    done = _callback;
    capture = 0;
    timer = -1;
    error = 0;
    message = "";
    event = method(self, function(_e)
    {
        if (_e.type != ScreenCaptureEventType.Failed) return;
        error = _e.error;
        message = _e.message;
    });
    start = function(_handle)
    {
        if (_handle <= 0) return _handle;
        capture = _handle;
        timer = time_source_create(time_source_global, 1, time_source_units_frames, method(self, look), [], -1);
        time_source_start(timer);
        return _handle;
    };
    look = function()
    {
        var _state = screen_capture_get_state(capture);
        if (_state == ScreenCaptureState.Closed) { time_source_destroy(timer); return; }   // taken back
        var _got = screen_capture_update(capture);
        if (!_got && error == 0 && _state != ScreenCaptureState.Ended) return;
        time_source_destroy(timer);
        var _answer = { error: 0, message: "", surface: -1, width: 0, height: 0 };
        if (_got)
        {
            // the surface changes hands instead of being copied
            var _v = __screen_capture_view(capture);
            _answer.surface = _v.surface;
            _answer.width = surface_get_width(_v.surface);
            _answer.height = surface_get_height(_v.surface);
            _v.surface = -1;
        }
        else
        {
            _answer.error = error != 0 ? error : ScreenCaptureError.NoPicture;
            _answer.message = message;
        }
        screen_capture_free(capture);
        done(_answer);
    };
}
