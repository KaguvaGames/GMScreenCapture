// ##### extgen :: Auto-generated file do not edit!! #####

// #####################################################################
// # Macros
// #####################################################################

// #####################################################################
// # Enums
// #####################################################################

enum ScreenCaptureError
{
    Ok = 0,
    NotSupported = -1,
    InvalidArgument = -2,
    InvalidHandle = -3,
    PermissionNeeded = -4,
    Cancelled = -5,
    NotFound = -6,
    Busy = -7,
    NeedsClick = -8,
    NoGraphics = -9,
    NoPicture = -10,
    Failed = -11
}

enum ScreenCaptureKind
{
    Unknown = 0,
    Monitor = 1,
    Window = 2,
    Tab = 4
}

enum ScreenCaptureState
{
    Closed = 0,
    Starting = 1,
    Running = 2,
    Minimised = 3,
    Ended = 4
}

enum ScreenCaptureEventType
{
    Started = 0,
    Resized = 1,
    Minimised = 2,
    Restored = 3,
    Ended = 4,
    Failed = 5
}

enum ScreenCaptureBackend
{
    None = 0,
    GraphicsCapture = 1,
    DesktopDuplication = 2,
    ScreenCaptureKit = 3,
    X11 = 4,
    Portal = 5,
    Browser = 6
}

enum ScreenCaptureFeature
{
    Monitors = 0,
    Windows = 1,
    Picker = 2,
    PointerChoice = 3,
    Hdr = 4,
    WindowState = 5
}

enum ScreenCapturePermission
{
    NotNeeded = 0,
    Granted = 1,
    Missing = 2,
    AsksEachTime = 3,
    NotSupported = 4
}

// #####################################################################
// # Constructors
// #####################################################################

/**
 * @returns {Struct.ScreenCaptureMonitor}
 */
function ScreenCaptureMonitor() constructor
{
    /**
     * Internally generated hash for quick validation
     * @ignore
     */
    static __uid = 2281463745;

    self.id = undefined;
    self.name = undefined;
    self.x = undefined;
    self.y = undefined;
    self.width = undefined;
    self.height = undefined;
    self.scale = undefined;
    self.refresh_rate = undefined;
    self.is_primary = undefined;
    self.is_hdr = undefined;

}

/**
 * @returns {Struct.ScreenCaptureWindow}
 */
function ScreenCaptureWindow() constructor
{
    /**
     * Internally generated hash for quick validation
     * @ignore
     */
    static __uid = 2992960213;

    self.id = undefined;
    self.title = undefined;
    self.app = undefined;
    self.x = undefined;
    self.y = undefined;
    self.width = undefined;
    self.height = undefined;
    self.is_minimised = undefined;
    self.is_own = undefined;

}

/**
 * @returns {Struct.ScreenCaptureOptions}
 */
function ScreenCaptureOptions() constructor
{
    /**
     * Internally generated hash for quick validation
     * @ignore
     */
    static __uid = 3957896413;

    self.max_fps = undefined;
    self.pointer = undefined;
    self.region_x = undefined;
    self.region_y = undefined;
    self.region_width = undefined;
    self.region_height = undefined;
    self.hdr = undefined;

}

/**
 * @returns {Struct.ScreenCaptureEvent}
 */
function ScreenCaptureEvent() constructor
{
    /**
     * Internally generated hash for quick validation
     * @ignore
     */
    static __uid = 4038114151;

    self.type = undefined;
    self.capture = undefined;
    self.error = undefined;
    self.message = undefined;
    self.width = undefined;
    self.height = undefined;

}

/**
 * @returns {Struct.ScreenCaptureInfo}
 */
function ScreenCaptureInfo() constructor
{
    /**
     * Internally generated hash for quick validation
     * @ignore
     */
    static __uid = 2587817789;

    self.error = undefined;
    self.state = undefined;
    self.kind = undefined;
    self.name = undefined;
    self.source_width = undefined;
    self.source_height = undefined;
    self.x = undefined;
    self.y = undefined;
    self.width = undefined;
    self.height = undefined;
    self.is_hdr = undefined;
    self.pictures = undefined;
    self.shown = undefined;
    self.skipped = undefined;
    self.fps = undefined;
    self.game_ms = undefined;
    self.thread_ms = undefined;
    self.is_gpu = undefined;

}

/**
 * @returns {Struct.ScreenCaptureMonitorList}
 */
function ScreenCaptureMonitorList() constructor
{
    /**
     * Internally generated hash for quick validation
     * @ignore
     */
    static __uid = 2943511245;

    self.error = undefined;
    self.count = undefined;
    self.monitors = undefined;

}

/**
 * @returns {Struct.ScreenCaptureWindowList}
 */
function ScreenCaptureWindowList() constructor
{
    /**
     * Internally generated hash for quick validation
     * @ignore
     */
    static __uid = 2783358961;

    self.error = undefined;
    self.count = undefined;
    self.windows = undefined;

}

// #####################################################################
// # Codecs
// #####################################################################

/**
 * @func __ScreenCaptureMonitor_encode(_inst, _buffer, _offset, _where)
 * @param {Struct.ScreenCaptureMonitor} _inst
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @param {String} _where
 * @ignore
 */
function __ScreenCaptureMonitor_encode(_inst, _buffer, _offset, _where = _GMFUNCTION_)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);
    with (_inst)
    {
        // field: id, type: Float64
        if (!is_numeric(self.id)) show_error($"{_where} :: self.id expected number", true);
        buffer_write(_buffer, buffer_f64, self.id);

        // field: name, type: String
        if (!is_string(self.name)) show_error($"{_where} :: self.name expected string", true);
        buffer_write(_buffer, buffer_u32, string_byte_length(self.name));
        buffer_write(_buffer, buffer_string, self.name);

        // field: x, type: Int32
        if (!is_numeric(self.x)) show_error($"{_where} :: self.x expected number", true);
        buffer_write(_buffer, buffer_s32, self.x);

        // field: y, type: Int32
        if (!is_numeric(self.y)) show_error($"{_where} :: self.y expected number", true);
        buffer_write(_buffer, buffer_s32, self.y);

        // field: width, type: Int32
        if (!is_numeric(self.width)) show_error($"{_where} :: self.width expected number", true);
        buffer_write(_buffer, buffer_s32, self.width);

        // field: height, type: Int32
        if (!is_numeric(self.height)) show_error($"{_where} :: self.height expected number", true);
        buffer_write(_buffer, buffer_s32, self.height);

        // field: scale, type: Float64
        if (!is_numeric(self.scale)) show_error($"{_where} :: self.scale expected number", true);
        buffer_write(_buffer, buffer_f64, self.scale);

        // field: refresh_rate, type: Float64
        if (!is_numeric(self.refresh_rate)) show_error($"{_where} :: self.refresh_rate expected number", true);
        buffer_write(_buffer, buffer_f64, self.refresh_rate);

        // field: is_primary, type: Bool
        if (!is_bool(self.is_primary)) show_error($"{_where} :: self.is_primary expected bool", true);
        buffer_write(_buffer, buffer_bool, self.is_primary);

        // field: is_hdr, type: Bool
        if (!is_bool(self.is_hdr)) show_error($"{_where} :: self.is_hdr expected bool", true);
        buffer_write(_buffer, buffer_bool, self.is_hdr);

    }
}

/**
 * @func __ScreenCaptureMonitor_decode(_buffer, _offset)
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @returns {Struct.ScreenCaptureMonitor}
 * @ignore
 */
function __ScreenCaptureMonitor_decode(_buffer, _offset)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);

    var _inst = new ScreenCaptureMonitor();
    with (_inst)
    {
        // field: id, type: Float64
        self.id = buffer_read(_buffer, buffer_f64);

        // field: name, type: String
        buffer_read(_buffer, buffer_u32);
        self.name = buffer_read(_buffer, buffer_string);

        // field: x, type: Int32
        self.x = buffer_read(_buffer, buffer_s32);

        // field: y, type: Int32
        self.y = buffer_read(_buffer, buffer_s32);

        // field: width, type: Int32
        self.width = buffer_read(_buffer, buffer_s32);

        // field: height, type: Int32
        self.height = buffer_read(_buffer, buffer_s32);

        // field: scale, type: Float64
        self.scale = buffer_read(_buffer, buffer_f64);

        // field: refresh_rate, type: Float64
        self.refresh_rate = buffer_read(_buffer, buffer_f64);

        // field: is_primary, type: Bool
        self.is_primary = bool(buffer_read(_buffer, buffer_bool));

        // field: is_hdr, type: Bool
        self.is_hdr = bool(buffer_read(_buffer, buffer_bool));

    }

    return _inst;
}

/**
 * @func __ScreenCaptureWindow_encode(_inst, _buffer, _offset, _where)
 * @param {Struct.ScreenCaptureWindow} _inst
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @param {String} _where
 * @ignore
 */
function __ScreenCaptureWindow_encode(_inst, _buffer, _offset, _where = _GMFUNCTION_)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);
    with (_inst)
    {
        // field: id, type: Float64
        if (!is_numeric(self.id)) show_error($"{_where} :: self.id expected number", true);
        buffer_write(_buffer, buffer_f64, self.id);

        // field: title, type: String
        if (!is_string(self.title)) show_error($"{_where} :: self.title expected string", true);
        buffer_write(_buffer, buffer_u32, string_byte_length(self.title));
        buffer_write(_buffer, buffer_string, self.title);

        // field: app, type: String
        if (!is_string(self.app)) show_error($"{_where} :: self.app expected string", true);
        buffer_write(_buffer, buffer_u32, string_byte_length(self.app));
        buffer_write(_buffer, buffer_string, self.app);

        // field: x, type: Int32
        if (!is_numeric(self.x)) show_error($"{_where} :: self.x expected number", true);
        buffer_write(_buffer, buffer_s32, self.x);

        // field: y, type: Int32
        if (!is_numeric(self.y)) show_error($"{_where} :: self.y expected number", true);
        buffer_write(_buffer, buffer_s32, self.y);

        // field: width, type: Int32
        if (!is_numeric(self.width)) show_error($"{_where} :: self.width expected number", true);
        buffer_write(_buffer, buffer_s32, self.width);

        // field: height, type: Int32
        if (!is_numeric(self.height)) show_error($"{_where} :: self.height expected number", true);
        buffer_write(_buffer, buffer_s32, self.height);

        // field: is_minimised, type: Bool
        if (!is_bool(self.is_minimised)) show_error($"{_where} :: self.is_minimised expected bool", true);
        buffer_write(_buffer, buffer_bool, self.is_minimised);

        // field: is_own, type: Bool
        if (!is_bool(self.is_own)) show_error($"{_where} :: self.is_own expected bool", true);
        buffer_write(_buffer, buffer_bool, self.is_own);

    }
}

/**
 * @func __ScreenCaptureWindow_decode(_buffer, _offset)
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @returns {Struct.ScreenCaptureWindow}
 * @ignore
 */
function __ScreenCaptureWindow_decode(_buffer, _offset)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);

    var _inst = new ScreenCaptureWindow();
    with (_inst)
    {
        // field: id, type: Float64
        self.id = buffer_read(_buffer, buffer_f64);

        // field: title, type: String
        buffer_read(_buffer, buffer_u32);
        self.title = buffer_read(_buffer, buffer_string);

        // field: app, type: String
        buffer_read(_buffer, buffer_u32);
        self.app = buffer_read(_buffer, buffer_string);

        // field: x, type: Int32
        self.x = buffer_read(_buffer, buffer_s32);

        // field: y, type: Int32
        self.y = buffer_read(_buffer, buffer_s32);

        // field: width, type: Int32
        self.width = buffer_read(_buffer, buffer_s32);

        // field: height, type: Int32
        self.height = buffer_read(_buffer, buffer_s32);

        // field: is_minimised, type: Bool
        self.is_minimised = bool(buffer_read(_buffer, buffer_bool));

        // field: is_own, type: Bool
        self.is_own = bool(buffer_read(_buffer, buffer_bool));

    }

    return _inst;
}

/**
 * @func __ScreenCaptureOptions_encode(_inst, _buffer, _offset, _where)
 * @param {Struct.ScreenCaptureOptions} _inst
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @param {String} _where
 * @ignore
 */
function __ScreenCaptureOptions_encode(_inst, _buffer, _offset, _where = _GMFUNCTION_)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);
    with (_inst)
    {
        // field: max_fps, type: optional<Float64>
        if (is_undefined(self.max_fps))
        {
            buffer_write(_buffer, buffer_bool, false);
        }
        else
        {
            buffer_write(_buffer, buffer_bool, true);
            if (!is_numeric(self.max_fps)) show_error($"{_where} :: self.max_fps expected number", true);
            buffer_write(_buffer, buffer_f64, self.max_fps);
        }

        // field: pointer, type: optional<Bool>
        if (is_undefined(self.pointer))
        {
            buffer_write(_buffer, buffer_bool, false);
        }
        else
        {
            buffer_write(_buffer, buffer_bool, true);
            if (!is_bool(self.pointer)) show_error($"{_where} :: self.pointer expected bool", true);
            buffer_write(_buffer, buffer_bool, self.pointer);
        }

        // field: region_x, type: optional<Int32>
        if (is_undefined(self.region_x))
        {
            buffer_write(_buffer, buffer_bool, false);
        }
        else
        {
            buffer_write(_buffer, buffer_bool, true);
            if (!is_numeric(self.region_x)) show_error($"{_where} :: self.region_x expected number", true);
            buffer_write(_buffer, buffer_s32, self.region_x);
        }

        // field: region_y, type: optional<Int32>
        if (is_undefined(self.region_y))
        {
            buffer_write(_buffer, buffer_bool, false);
        }
        else
        {
            buffer_write(_buffer, buffer_bool, true);
            if (!is_numeric(self.region_y)) show_error($"{_where} :: self.region_y expected number", true);
            buffer_write(_buffer, buffer_s32, self.region_y);
        }

        // field: region_width, type: optional<Int32>
        if (is_undefined(self.region_width))
        {
            buffer_write(_buffer, buffer_bool, false);
        }
        else
        {
            buffer_write(_buffer, buffer_bool, true);
            if (!is_numeric(self.region_width)) show_error($"{_where} :: self.region_width expected number", true);
            buffer_write(_buffer, buffer_s32, self.region_width);
        }

        // field: region_height, type: optional<Int32>
        if (is_undefined(self.region_height))
        {
            buffer_write(_buffer, buffer_bool, false);
        }
        else
        {
            buffer_write(_buffer, buffer_bool, true);
            if (!is_numeric(self.region_height)) show_error($"{_where} :: self.region_height expected number", true);
            buffer_write(_buffer, buffer_s32, self.region_height);
        }

        // field: hdr, type: optional<Bool>
        if (is_undefined(self.hdr))
        {
            buffer_write(_buffer, buffer_bool, false);
        }
        else
        {
            buffer_write(_buffer, buffer_bool, true);
            if (!is_bool(self.hdr)) show_error($"{_where} :: self.hdr expected bool", true);
            buffer_write(_buffer, buffer_bool, self.hdr);
        }

    }
}

/**
 * @func __ScreenCaptureOptions_decode(_buffer, _offset)
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @returns {Struct.ScreenCaptureOptions}
 * @ignore
 */
function __ScreenCaptureOptions_decode(_buffer, _offset)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);

    var _inst = new ScreenCaptureOptions();
    with (_inst)
    {
        // field: max_fps, type: optional<Float64>
        if (buffer_read(_buffer, buffer_bool))
        {
            self.max_fps = buffer_read(_buffer, buffer_f64);
        }
        else
        {
            self.max_fps = undefined;
        }

        // field: pointer, type: optional<Bool>
        if (buffer_read(_buffer, buffer_bool))
        {
            self.pointer = bool(buffer_read(_buffer, buffer_bool));
        }
        else
        {
            self.pointer = undefined;
        }

        // field: region_x, type: optional<Int32>
        if (buffer_read(_buffer, buffer_bool))
        {
            self.region_x = buffer_read(_buffer, buffer_s32);
        }
        else
        {
            self.region_x = undefined;
        }

        // field: region_y, type: optional<Int32>
        if (buffer_read(_buffer, buffer_bool))
        {
            self.region_y = buffer_read(_buffer, buffer_s32);
        }
        else
        {
            self.region_y = undefined;
        }

        // field: region_width, type: optional<Int32>
        if (buffer_read(_buffer, buffer_bool))
        {
            self.region_width = buffer_read(_buffer, buffer_s32);
        }
        else
        {
            self.region_width = undefined;
        }

        // field: region_height, type: optional<Int32>
        if (buffer_read(_buffer, buffer_bool))
        {
            self.region_height = buffer_read(_buffer, buffer_s32);
        }
        else
        {
            self.region_height = undefined;
        }

        // field: hdr, type: optional<Bool>
        if (buffer_read(_buffer, buffer_bool))
        {
            self.hdr = bool(buffer_read(_buffer, buffer_bool));
        }
        else
        {
            self.hdr = undefined;
        }

    }

    return _inst;
}

/**
 * @func __ScreenCaptureEvent_encode(_inst, _buffer, _offset, _where)
 * @param {Struct.ScreenCaptureEvent} _inst
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @param {String} _where
 * @ignore
 */
function __ScreenCaptureEvent_encode(_inst, _buffer, _offset, _where = _GMFUNCTION_)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);
    with (_inst)
    {
        // field: type, type: enum ScreenCaptureEventType

        if (!is_numeric(self.type)) show_error($"{_where} :: self.type expected number", true);
        buffer_write(_buffer, buffer_s32, self.type);

        // field: capture, type: Int32
        if (!is_numeric(self.capture)) show_error($"{_where} :: self.capture expected number", true);
        buffer_write(_buffer, buffer_s32, self.capture);

        // field: error, type: Int32
        if (!is_numeric(self.error)) show_error($"{_where} :: self.error expected number", true);
        buffer_write(_buffer, buffer_s32, self.error);

        // field: message, type: String
        if (!is_string(self.message)) show_error($"{_where} :: self.message expected string", true);
        buffer_write(_buffer, buffer_u32, string_byte_length(self.message));
        buffer_write(_buffer, buffer_string, self.message);

        // field: width, type: Int32
        if (!is_numeric(self.width)) show_error($"{_where} :: self.width expected number", true);
        buffer_write(_buffer, buffer_s32, self.width);

        // field: height, type: Int32
        if (!is_numeric(self.height)) show_error($"{_where} :: self.height expected number", true);
        buffer_write(_buffer, buffer_s32, self.height);

    }
}

/**
 * @func __ScreenCaptureEvent_decode(_buffer, _offset)
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @returns {Struct.ScreenCaptureEvent}
 * @ignore
 */
function __ScreenCaptureEvent_decode(_buffer, _offset)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);

    var _inst = new ScreenCaptureEvent();
    with (_inst)
    {
        // field: type, type: enum ScreenCaptureEventType
        self.type = buffer_read(_buffer, buffer_s32);

        // field: capture, type: Int32
        self.capture = buffer_read(_buffer, buffer_s32);

        // field: error, type: Int32
        self.error = buffer_read(_buffer, buffer_s32);

        // field: message, type: String
        buffer_read(_buffer, buffer_u32);
        self.message = buffer_read(_buffer, buffer_string);

        // field: width, type: Int32
        self.width = buffer_read(_buffer, buffer_s32);

        // field: height, type: Int32
        self.height = buffer_read(_buffer, buffer_s32);

    }

    return _inst;
}

/**
 * @func __ScreenCaptureInfo_encode(_inst, _buffer, _offset, _where)
 * @param {Struct.ScreenCaptureInfo} _inst
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @param {String} _where
 * @ignore
 */
function __ScreenCaptureInfo_encode(_inst, _buffer, _offset, _where = _GMFUNCTION_)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);
    with (_inst)
    {
        // field: error, type: Int32
        if (!is_numeric(self.error)) show_error($"{_where} :: self.error expected number", true);
        buffer_write(_buffer, buffer_s32, self.error);

        // field: state, type: enum ScreenCaptureState

        if (!is_numeric(self.state)) show_error($"{_where} :: self.state expected number", true);
        buffer_write(_buffer, buffer_s32, self.state);

        // field: kind, type: enum ScreenCaptureKind

        if (!is_numeric(self.kind)) show_error($"{_where} :: self.kind expected number", true);
        buffer_write(_buffer, buffer_s32, self.kind);

        // field: name, type: String
        if (!is_string(self.name)) show_error($"{_where} :: self.name expected string", true);
        buffer_write(_buffer, buffer_u32, string_byte_length(self.name));
        buffer_write(_buffer, buffer_string, self.name);

        // field: source_width, type: Int32
        if (!is_numeric(self.source_width)) show_error($"{_where} :: self.source_width expected number", true);
        buffer_write(_buffer, buffer_s32, self.source_width);

        // field: source_height, type: Int32
        if (!is_numeric(self.source_height)) show_error($"{_where} :: self.source_height expected number", true);
        buffer_write(_buffer, buffer_s32, self.source_height);

        // field: x, type: Int32
        if (!is_numeric(self.x)) show_error($"{_where} :: self.x expected number", true);
        buffer_write(_buffer, buffer_s32, self.x);

        // field: y, type: Int32
        if (!is_numeric(self.y)) show_error($"{_where} :: self.y expected number", true);
        buffer_write(_buffer, buffer_s32, self.y);

        // field: width, type: Int32
        if (!is_numeric(self.width)) show_error($"{_where} :: self.width expected number", true);
        buffer_write(_buffer, buffer_s32, self.width);

        // field: height, type: Int32
        if (!is_numeric(self.height)) show_error($"{_where} :: self.height expected number", true);
        buffer_write(_buffer, buffer_s32, self.height);

        // field: is_hdr, type: Bool
        if (!is_bool(self.is_hdr)) show_error($"{_where} :: self.is_hdr expected bool", true);
        buffer_write(_buffer, buffer_bool, self.is_hdr);

        // field: pictures, type: Float64
        if (!is_numeric(self.pictures)) show_error($"{_where} :: self.pictures expected number", true);
        buffer_write(_buffer, buffer_f64, self.pictures);

        // field: shown, type: Float64
        if (!is_numeric(self.shown)) show_error($"{_where} :: self.shown expected number", true);
        buffer_write(_buffer, buffer_f64, self.shown);

        // field: skipped, type: Float64
        if (!is_numeric(self.skipped)) show_error($"{_where} :: self.skipped expected number", true);
        buffer_write(_buffer, buffer_f64, self.skipped);

        // field: fps, type: Float64
        if (!is_numeric(self.fps)) show_error($"{_where} :: self.fps expected number", true);
        buffer_write(_buffer, buffer_f64, self.fps);

        // field: game_ms, type: Float64
        if (!is_numeric(self.game_ms)) show_error($"{_where} :: self.game_ms expected number", true);
        buffer_write(_buffer, buffer_f64, self.game_ms);

        // field: thread_ms, type: Float64
        if (!is_numeric(self.thread_ms)) show_error($"{_where} :: self.thread_ms expected number", true);
        buffer_write(_buffer, buffer_f64, self.thread_ms);

        // field: is_gpu, type: Bool
        if (!is_bool(self.is_gpu)) show_error($"{_where} :: self.is_gpu expected bool", true);
        buffer_write(_buffer, buffer_bool, self.is_gpu);

    }
}

/**
 * @func __ScreenCaptureInfo_decode(_buffer, _offset)
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @returns {Struct.ScreenCaptureInfo}
 * @ignore
 */
function __ScreenCaptureInfo_decode(_buffer, _offset)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);

    var _inst = new ScreenCaptureInfo();
    with (_inst)
    {
        // field: error, type: Int32
        self.error = buffer_read(_buffer, buffer_s32);

        // field: state, type: enum ScreenCaptureState
        self.state = buffer_read(_buffer, buffer_s32);

        // field: kind, type: enum ScreenCaptureKind
        self.kind = buffer_read(_buffer, buffer_s32);

        // field: name, type: String
        buffer_read(_buffer, buffer_u32);
        self.name = buffer_read(_buffer, buffer_string);

        // field: source_width, type: Int32
        self.source_width = buffer_read(_buffer, buffer_s32);

        // field: source_height, type: Int32
        self.source_height = buffer_read(_buffer, buffer_s32);

        // field: x, type: Int32
        self.x = buffer_read(_buffer, buffer_s32);

        // field: y, type: Int32
        self.y = buffer_read(_buffer, buffer_s32);

        // field: width, type: Int32
        self.width = buffer_read(_buffer, buffer_s32);

        // field: height, type: Int32
        self.height = buffer_read(_buffer, buffer_s32);

        // field: is_hdr, type: Bool
        self.is_hdr = bool(buffer_read(_buffer, buffer_bool));

        // field: pictures, type: Float64
        self.pictures = buffer_read(_buffer, buffer_f64);

        // field: shown, type: Float64
        self.shown = buffer_read(_buffer, buffer_f64);

        // field: skipped, type: Float64
        self.skipped = buffer_read(_buffer, buffer_f64);

        // field: fps, type: Float64
        self.fps = buffer_read(_buffer, buffer_f64);

        // field: game_ms, type: Float64
        self.game_ms = buffer_read(_buffer, buffer_f64);

        // field: thread_ms, type: Float64
        self.thread_ms = buffer_read(_buffer, buffer_f64);

        // field: is_gpu, type: Bool
        self.is_gpu = bool(buffer_read(_buffer, buffer_bool));

    }

    return _inst;
}

/**
 * @func __ScreenCaptureMonitorList_encode(_inst, _buffer, _offset, _where)
 * @param {Struct.ScreenCaptureMonitorList} _inst
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @param {String} _where
 * @ignore
 */
function __ScreenCaptureMonitorList_encode(_inst, _buffer, _offset, _where = _GMFUNCTION_)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);
    with (_inst)
    {
        // field: error, type: Int32
        if (!is_numeric(self.error)) show_error($"{_where} :: self.error expected number", true);
        buffer_write(_buffer, buffer_s32, self.error);

        // field: count, type: Int32
        if (!is_numeric(self.count)) show_error($"{_where} :: self.count expected number", true);
        buffer_write(_buffer, buffer_s32, self.count);

        // field: monitors, type: struct ScreenCaptureMonitor[]
        if (!is_array(self.monitors)) show_error($"{_where} :: self.monitors expected array", true);
        var __length__ = array_length(self.monitors);
        buffer_write(_buffer, buffer_u32, __length__);
        for (var _i = 0; _i < __length__; ++_i)
        {
            if (self.monitors[_i].__uid != 2281463745) show_error($"{_where} :: self.monitors[_i] expected ScreenCaptureMonitor", true);
            __ScreenCaptureMonitor_encode(self.monitors[_i], _buffer, buffer_tell(_buffer), _where);
        }

    }
}

/**
 * @func __ScreenCaptureMonitorList_decode(_buffer, _offset)
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @returns {Struct.ScreenCaptureMonitorList}
 * @ignore
 */
function __ScreenCaptureMonitorList_decode(_buffer, _offset)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);

    var _inst = new ScreenCaptureMonitorList();
    with (_inst)
    {
        // field: error, type: Int32
        self.error = buffer_read(_buffer, buffer_s32);

        // field: count, type: Int32
        self.count = buffer_read(_buffer, buffer_s32);

        // field: monitors, type: struct ScreenCaptureMonitor[]
        var __length__ = buffer_read(_buffer, buffer_u32);
        self.monitors = array_create(__length__);
        for (var _i = 0; _i < __length__; ++_i)
        {
            self.monitors[_i] = __ScreenCaptureMonitor_decode(_buffer, buffer_tell(_buffer));
        }

    }

    return _inst;
}

/**
 * @func __ScreenCaptureWindowList_encode(_inst, _buffer, _offset, _where)
 * @param {Struct.ScreenCaptureWindowList} _inst
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @param {String} _where
 * @ignore
 */
function __ScreenCaptureWindowList_encode(_inst, _buffer, _offset, _where = _GMFUNCTION_)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);
    with (_inst)
    {
        // field: error, type: Int32
        if (!is_numeric(self.error)) show_error($"{_where} :: self.error expected number", true);
        buffer_write(_buffer, buffer_s32, self.error);

        // field: count, type: Int32
        if (!is_numeric(self.count)) show_error($"{_where} :: self.count expected number", true);
        buffer_write(_buffer, buffer_s32, self.count);

        // field: windows, type: struct ScreenCaptureWindow[]
        if (!is_array(self.windows)) show_error($"{_where} :: self.windows expected array", true);
        var __length__ = array_length(self.windows);
        buffer_write(_buffer, buffer_u32, __length__);
        for (var _i = 0; _i < __length__; ++_i)
        {
            if (self.windows[_i].__uid != 2992960213) show_error($"{_where} :: self.windows[_i] expected ScreenCaptureWindow", true);
            __ScreenCaptureWindow_encode(self.windows[_i], _buffer, buffer_tell(_buffer), _where);
        }

    }
}

/**
 * @func __ScreenCaptureWindowList_decode(_buffer, _offset)
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @returns {Struct.ScreenCaptureWindowList}
 * @ignore
 */
function __ScreenCaptureWindowList_decode(_buffer, _offset)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);

    var _inst = new ScreenCaptureWindowList();
    with (_inst)
    {
        // field: error, type: Int32
        self.error = buffer_read(_buffer, buffer_s32);

        // field: count, type: Int32
        self.count = buffer_read(_buffer, buffer_s32);

        // field: windows, type: struct ScreenCaptureWindow[]
        var __length__ = buffer_read(_buffer, buffer_u32);
        self.windows = array_create(__length__);
        for (var _i = 0; _i < __length__; ++_i)
        {
            self.windows[_i] = __ScreenCaptureWindow_decode(_buffer, buffer_tell(_buffer));
        }

    }

    return _inst;
}

// #####################################################################
// # Functions
// #####################################################################

// Skipping function screen_capture_get_version (no wrapper is required)


// Skipping function screen_capture_last_error_code (no wrapper is required)


// Skipping function screen_capture_last_error (no wrapper is required)


// Skipping function screen_capture_is_supported (no wrapper is required)


// Skipping function screen_capture_supports (no wrapper is required)


// Skipping function screen_capture_get_backend (no wrapper is required)


// Skipping function screen_capture_get_permission (no wrapper is required)


// Skipping function screen_capture_request_permission (no wrapper is required)


/**
 * @returns {Struct.ScreenCaptureMonitorList}
 */
function screen_capture_get_monitors()
{
    var __available__ = __GMScreenCapture_is_available();
    if (!__available__) return;

    var __ret_buffer__ = __ext_core_get_ret_buffer();

    var __return_value__ = __screen_capture_get_monitors(buffer_get_address(__ret_buffer__), buffer_get_size(__ret_buffer__));

    var __result__ = undefined;
    __result__ = __ScreenCaptureMonitorList_decode(__ret_buffer__, buffer_tell(__ret_buffer__));
    return __result__;
}

/**
 * @param {Bool} _with_own
 * @returns {Struct.ScreenCaptureWindowList}
 */
function screen_capture_get_windows(_with_own)
{
    var __available__ = __GMScreenCapture_is_available();
    if (!__available__) return;

    var __ret_buffer__ = __ext_core_get_ret_buffer(65536); // tools/patch_callbacks_web.py

    var __return_value__ = __screen_capture_get_windows(_with_own, buffer_get_address(__ret_buffer__), buffer_get_size(__ret_buffer__));

    var __result__ = undefined;
    __result__ = __ScreenCaptureWindowList_decode(__ret_buffer__, buffer_tell(__ret_buffer__));
    return __result__;
}

/**
 * @param {Real} _id
 * @param {Struct.ScreenCaptureOptions} _options
 * @param {Function} _callback
 * @returns {Real}
 */
function screen_capture_start_monitor(_id, _options, _callback)
{
    var __available__ = __GMScreenCapture_is_available();
    if (!__available__) return;

    var __dispatcher__ = __GMScreenCapture_get_dispatcher();

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _id, type: Float64
    if (!is_numeric(_id)) show_error($"{_GMFUNCTION_} :: _id expected number", true);
    buffer_write(__args_buffer__, buffer_f64, _id);

    // param: _options, type: optional<struct ScreenCaptureOptions>
    if (is_undefined(_options))
    {
        buffer_write(__args_buffer__, buffer_bool, false);
    }
    else
    {
        buffer_write(__args_buffer__, buffer_bool, true);
        if (_options.__uid != 3957896413) show_error($"{_GMFUNCTION_} :: _options expected ScreenCaptureOptions", true);
        __ScreenCaptureOptions_encode(_options, __args_buffer__, buffer_tell(__args_buffer__), _GMFUNCTION_);
    }

    // param: _callback, type: Function
    if (!is_callable(_callback)) show_error($"{_GMFUNCTION_} :: _callback expected callable type", true);
    var _callback_handle = __ext_core_function_register(_callback, __dispatcher__);
    buffer_write(__args_buffer__, buffer_u64, _callback_handle);

    var __return_value__ = __screen_capture_start_monitor(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

/**
 * @param {Real} _id
 * @param {Struct.ScreenCaptureOptions} _options
 * @param {Function} _callback
 * @returns {Real}
 */
function screen_capture_start_window(_id, _options, _callback)
{
    var __available__ = __GMScreenCapture_is_available();
    if (!__available__) return;

    var __dispatcher__ = __GMScreenCapture_get_dispatcher();

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _id, type: Float64
    if (!is_numeric(_id)) show_error($"{_GMFUNCTION_} :: _id expected number", true);
    buffer_write(__args_buffer__, buffer_f64, _id);

    // param: _options, type: optional<struct ScreenCaptureOptions>
    if (is_undefined(_options))
    {
        buffer_write(__args_buffer__, buffer_bool, false);
    }
    else
    {
        buffer_write(__args_buffer__, buffer_bool, true);
        if (_options.__uid != 3957896413) show_error($"{_GMFUNCTION_} :: _options expected ScreenCaptureOptions", true);
        __ScreenCaptureOptions_encode(_options, __args_buffer__, buffer_tell(__args_buffer__), _GMFUNCTION_);
    }

    // param: _callback, type: Function
    if (!is_callable(_callback)) show_error($"{_GMFUNCTION_} :: _callback expected callable type", true);
    var _callback_handle = __ext_core_function_register(_callback, __dispatcher__);
    buffer_write(__args_buffer__, buffer_u64, _callback_handle);

    var __return_value__ = __screen_capture_start_window(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

/**
 * @param {Real} _kinds
 * @param {Struct.ScreenCaptureOptions} _options
 * @param {Function} _callback
 * @returns {Real}
 */
function screen_capture_start_picker(_kinds, _options, _callback)
{
    var __available__ = __GMScreenCapture_is_available();
    if (!__available__) return;

    var __dispatcher__ = __GMScreenCapture_get_dispatcher();

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _kinds, type: Int32
    if (!is_numeric(_kinds)) show_error($"{_GMFUNCTION_} :: _kinds expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _kinds);

    // param: _options, type: optional<struct ScreenCaptureOptions>
    if (is_undefined(_options))
    {
        buffer_write(__args_buffer__, buffer_bool, false);
    }
    else
    {
        buffer_write(__args_buffer__, buffer_bool, true);
        if (_options.__uid != 3957896413) show_error($"{_GMFUNCTION_} :: _options expected ScreenCaptureOptions", true);
        __ScreenCaptureOptions_encode(_options, __args_buffer__, buffer_tell(__args_buffer__), _GMFUNCTION_);
    }

    // param: _callback, type: Function
    if (!is_callable(_callback)) show_error($"{_GMFUNCTION_} :: _callback expected callable type", true);
    var _callback_handle = __ext_core_function_register(_callback, __dispatcher__);
    buffer_write(__args_buffer__, buffer_u64, _callback_handle);

    var __return_value__ = __screen_capture_start_picker(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

// Skipping function screen_capture_stop (no wrapper is required)


// Skipping function screen_capture_shutdown (no wrapper is required)


// Skipping function screen_capture_get_state (no wrapper is required)


// Skipping function screen_capture_get_width (no wrapper is required)


// Skipping function screen_capture_get_height (no wrapper is required)


/**
 * @param {Real} _capture
 * @returns {Struct.ScreenCaptureInfo}
 */
function screen_capture_get_info(_capture)
{
    var __available__ = __GMScreenCapture_is_available();
    if (!__available__) return;

    var __ret_buffer__ = __ext_core_get_ret_buffer();

    var __return_value__ = __screen_capture_get_info(_capture, buffer_get_address(__ret_buffer__), buffer_get_size(__ret_buffer__));

    var __result__ = undefined;
    __result__ = __ScreenCaptureInfo_decode(__ret_buffer__, buffer_tell(__ret_buffer__));
    return __result__;
}

// Skipping function screen_capture_set_region (no wrapper is required)


// Skipping function screen_capture_set_max_fps (no wrapper is required)


// Skipping function screen_capture_set_pointer (no wrapper is required)


// Skipping function __screen_capture_set_graphics (no wrapper is required)


// Skipping function __screen_capture_poll (no wrapper is required)


// Skipping function __screen_capture_is_hdr (no wrapper is required)


// Skipping function __screen_capture_draw_target (no wrapper is required)


/// @ignore
function __GMScreenCapture_get_decoders()
{
    static __decoders__ = [
        __ScreenCaptureMonitor_decode,
        __ScreenCaptureWindow_decode,
        __ScreenCaptureOptions_decode,
        __ScreenCaptureEvent_decode,
        __ScreenCaptureInfo_decode,
        __ScreenCaptureMonitorList_decode,
        __ScreenCaptureWindowList_decode
    ];
    return __decoders__;
}
/// @ignore
function __GMScreenCapture_get_dispatcher()
{
    static __dispatcher__ = new __GMNativeFunctionDispatcher(function(_buffer, _size) {
        // tools/patch_callbacks_web.py
        var _n = __GMScreenCapture_invocation_handler(_buffer, _size);
        if (_n > 0 && os_browser != browser_not_a_browser)
        {
            var _b = __ext_core_get_async_buffer(); // writes "undefined" over the first byte
            buffer_set_used_size(_b, _n);
            buffer_poke(_b, 0, buffer_u8, EXT_CORE_GM_TYPE_ARRAY);
        }
        return _n;
    }, __GMScreenCapture_get_decoders());
    return __dispatcher__;
}
/// @ignore
function __GMScreenCapture_is_available()
{
    static __available__ = extension_exists("GMScreenCapture");
    return __available__;
}
// #####################################################################
// # Exports
// #####################################################################

#export ScreenCaptureError, ScreenCaptureKind, ScreenCaptureState, ScreenCaptureEventType, ScreenCaptureBackend, ScreenCaptureFeature, ScreenCapturePermission, ScreenCaptureMonitor, ScreenCaptureWindow, ScreenCaptureOptions, ScreenCaptureEvent, ScreenCaptureInfo, ScreenCaptureMonitorList, ScreenCaptureWindowList, screen_capture_get_monitors, screen_capture_get_windows, screen_capture_start_monitor, screen_capture_start_window, screen_capture_start_picker, screen_capture_get_info
