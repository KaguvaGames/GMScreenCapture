// GMScreenCapture for HTML5: getDisplayMedia, with the same screen_capture_* functions as the native platforms.
//
// extgen has no web target, so this file speaks extgen's wire format itself: the generated GML wrappers (scripts/GMScreenCapture_API)
// call the same external functions (__EXT_NATIVE__screen_capture_*). In an HTML5 build buffer_get_address() returns the buffer's
// ArrayBuffer: arguments are read here, answers written here, and events are queued here and handed to ExtensionCore by
// __EXT_NATIVE__GMScreenCapture_invocation_handler, like code_gen/core/GMExtWire.h does natively.
// The rules (states, checks, messages) are those of source/src/core/gsc_engine.cpp: keep them in step.
//
// The browser's own dialog is the only way to start, and the browser's own sign stays while it runs. The picture goes from its <video>
// straight into the game's surface; nothing is kept, sent or saved.
(function () {
    "use strict";

    var OK = 0, NOT_SUPPORTED = -1, INVALID_ARGUMENT = -2, INVALID_HANDLE = -3, CANCELLED = -5, NOT_FOUND = -6, BUSY = -7, NEEDS_CLICK = -8,
        NO_GRAPHICS = -9, NO_PICTURE = -10, FAILED = -11;
    var CLOSED = 0, STARTING = 1, RUNNING = 2, ENDED = 4;
    var EV_STARTED = 0, EV_RESIZED = 1, EV_ENDED = 4, EV_FAILED = 5;
    var MONITOR = 1, WINDOW = 2, TAB = 4;
    var BACKEND_BROWSER = 6, ASKS_EACH_TIME = 3, PERMISSION_NOT_SUPPORTED = 4;
    var WORDS = {};
    WORDS[OK] = "";
    WORDS[INVALID_ARGUMENT] = "a value is out of range";
    WORDS[INVALID_HANDLE] = "there is no such capture";
    WORDS[CANCELLED] = "nothing was picked";
    WORDS[NOT_FOUND] = "there is no such monitor or window";
    WORDS[BUSY] = "the browser's picker is already open";
    WORDS[NEEDS_CLICK] = "a browser only asks right after a click";
    WORDS[NO_GRAPHICS] = "the game does not draw with WebGL";
    WORDS[NO_PICTURE] = "no picture has arrived yet";
    WORDS[FAILED] = "the browser refused";

    // ------------------------------------------------------------------------------------------------ wire

    // ExtensionCore's tags, and the place of ScreenCaptureEvent in __GMScreenCapture_get_decoders
    var TAG_ARRAY = 254, TAG_TYPED_STRUCT = 249, CODEC_EVENT = 3, CMD_EXECUTE = 1, CMD_RELEASE = 2;
    var enc = new TextEncoder(), f64 = new DataView(new ArrayBuffer(8));

    function Reader(ab) { this.dv = new DataView(ab); this.u8 = new Uint8Array(ab); this.pos = 0; }
    Reader.prototype = {
        bool: function () { return this.dv.getUint8(this.pos++) !== 0; },
        i32: function () { this.pos += 4; return this.dv.getInt32(this.pos - 4, true); },
        f64: function () { this.pos += 8; return this.dv.getFloat64(this.pos - 8, true); },
        opt: function (read, other) { return this.bool() ? read.call(this) : other; },
        fn: function () { this.pos += 8; return new Callback(this.u8.slice(this.pos - 8, this.pos)); },
        options: function () {
            var o = { fps: 0, pointer: true, x: 0, y: 0, w: 0, h: 0, hdr: false };
            if (!this.bool()) return o;
            o.fps = this.opt(this.f64, 0);
            o.pointer = this.opt(this.bool, true);
            o.x = this.opt(this.i32, 0);
            o.y = this.opt(this.i32, 0);
            o.w = this.opt(this.i32, 0);
            o.h = this.opt(this.i32, 0);
            o.hdr = this.opt(this.bool, false);
            return o;
        }
    };
    function Writer() { this.bytes = []; }
    Writer.prototype = {
        u8: function (v) { this.bytes.push(v & 255); },
        raw: function (a) { for (var i = 0; i < a.length; i++) this.bytes.push(a[i]); },
        u16: function (v) { this.u8(v); this.u8(v >> 8); },
        i32: function (v) { v |= 0; this.u8(v); this.u8(v >> 8); this.u8(v >> 16); this.u8(v >>> 24); },
        f64: function (v) { f64.setFloat64(0, +v, true); for (var i = 0; i < 8; i++) this.u8(f64.getUint8(i)); },
        str: function (s) { var b = enc.encode(s); this.i32(b.length); this.raw(b); this.u8(0); }
    };
    function answer(ab, size, write) {
        var w = new Writer(), u8 = new Uint8Array(ab);
        write(w);
        if (w.bytes.length > Math.min(size, u8.length)) return -w.bytes.length;
        u8.set(w.bytes, 0);
        return w.bytes.length;
    }

    var queue = []; // ExtensionCore empties it every frame
    function Callback(handle) { this.handle = handle; this.gone = false; }
    Callback.prototype = {
        call: function (c, type, error, message) {
            if (this.gone) return;
            var w = new Writer();
            w.raw(this.handle); w.u8(CMD_EXECUTE); w.u8(TAG_ARRAY); w.u16(1); w.u8(TAG_TYPED_STRUCT); w.i32(CODEC_EVENT);
            w.i32(type); w.i32(c.handle); w.i32(error); w.str(message); w.i32(c.w); w.i32(c.h);
            queue.push(w.bytes);
        },
        release: function () {
            if (this.gone) return;
            this.gone = true;
            var w = new Writer();
            w.raw(this.handle); w.u8(CMD_RELEASE);
            queue.push(w.bytes);
        }
    };

    // ------------------------------------------------------------------------------------------------ state

    var captures = {}, next = 1, picking = false, code = OK, text = "";
    function good() { code = OK; text = ""; return OK; }
    function fail(c, why) { code = c; text = why || WORDS[c]; return c; }
    function find(h) { good(); var c = captures[h]; if (!c) fail(INVALID_HANDLE); return c; }
    function now() { return performance.now(); }

    function reason() { // why not; "" when it works
        var m = navigator.mediaDevices, p = document.featurePolicy || document.permissionsPolicy;
        if (window.isSecureContext === false) return "the page needs https";
        if (!m || !m.getDisplayMedia) return "this browser can't capture screens (no phone's can)";
        if (p && p.allowsFeature && !p.allowsFeature("display-capture")) return "the page around the game doesn't allow it: its iframe needs allow=\"display-capture\"";
        return "";
    }
    function pointerChoice() { var m = navigator.mediaDevices; return !!(m && m.getSupportedConstraints && m.getSupportedConstraints().cursor); }

    function Capture(o, cb) {
        this.handle = next++; this.o = o; this.cb = cb; this.state = STARTING; this.kind = 0; this.name = "";
        this.video = null; this.track = null; this.w = 0; this.h = 0;
        this.number = 0; this.drawn = 0; this.part = null; this.due = 0; this.shown = 0; this.ms = 0; this.times = [];
        this.texture = null; this.canvas = null;
    }
    Capture.prototype = {
        region: function () {
            var o = this.o;
            if (o.w <= 0 || o.h <= 0) return { x: 0, y: 0, w: this.w, h: this.h };
            var l = Math.max(0, o.x), t = Math.max(0, o.y), r = Math.min(this.w, o.x + o.w), b = Math.min(this.h, o.y + o.h);
            return r > l && b > t ? { x: l, y: t, w: r - l, h: b - t } : { x: 0, y: 0, w: 0, h: 0 };
        },
        refused: function (c, why) {
            if (this.state === CLOSED || this.state === ENDED) return;
            this.state = ENDED;
            this.cb.call(this, EV_FAILED, c, why || WORDS[c]);
        },
        got: function (stream) {
            var me = this, track = stream.getVideoTracks()[0], v = document.createElement("video");
            if (this.state === CLOSED || !track) { // stopped while the dialog was open
                stream.getTracks().forEach(function (t) { t.stop(); });
                this.refused(FAILED, "the browser gave no picture");
                return;
            }
            var s = track.getSettings ? track.getSettings() : {};
            this.kind = { monitor: MONITOR, window: WINDOW, browser: TAB }[s.displaySurface] || 0;
            this.track = track;
            this.video = v;
            v.muted = true;
            v.playsInline = true;
            v.srcObject = stream;
            track.addEventListener("ended", function () { me.over("the player or the browser ended it"); });
            var seen = function () {
                if (me.state === CLOSED || me.state === ENDED) return;
                me.frame();
                wait();
            };
            var last = -1, wait = v.requestVideoFrameCallback ? function () { v.requestVideoFrameCallback(seen); } : function () {
                requestAnimationFrame(function () { // browsers without it: look at the video's clock
                    if (me.state === CLOSED || me.state === ENDED) return;
                    if (v.readyState >= 2 && v.currentTime !== last) { last = v.currentTime; me.frame(); }
                    wait();
                });
            };
            wait();
            var p = v.play();
            if (p && p.catch) p.catch(function (e) { me.refused(FAILED, String(e && e.message || e)); });
        },
        frame: function () {
            var w = this.video.videoWidth, h = this.video.videoHeight;
            if (!w || !h) return;
            var other = w !== this.w || h !== this.h;
            this.w = w;
            this.h = h;
            this.number++;
            if (this.state === STARTING) { this.state = RUNNING; this.cb.call(this, EV_STARTED, OK, ""); }
            else if (other) this.cb.call(this, EV_RESIZED, OK, "");
        },
        over: function (why) {
            if (this.state === STARTING) return this.refused(NOT_FOUND, why);
            if (this.state !== RUNNING) return;
            this.state = ENDED;
            this.cb.call(this, EV_ENDED, OK, why);
        },
        close: function () {
            this.state = CLOSED;
            if (this.track) this.track.stop(); // the browser's sign goes away
            if (this.video) this.video.srcObject = null;
            this.video = this.track = this.texture = this.canvas = null;
            this.cb.release();
            delete captures[this.handle];
        }
    };

    function checkOptions(o) {
        var far = 1 << 20;
        if (!(o.fps >= 0 && o.fps <= 1000)) return fail(INVALID_ARGUMENT, "max_fps must be from 0 to 1000");
        if (Math.abs(o.x) > far || Math.abs(o.y) > far || o.w < 0 || o.h < 0 || o.w > far || o.h > far) return fail(INVALID_ARGUMENT, "the region is out of range");
        if (Object.keys(captures).length >= 64) return fail(FAILED, "64 captures are running already");
        if (o.hdr) return fail(NOT_SUPPORTED, "browsers give no bright colours");
        if (!o.pointer && !pointerChoice()) return fail(NOT_SUPPORTED, "this browser always decides about the pointer itself");
        return good();
    }
    // Monitors and windows by id: a browser never tells them. Wrong options are still told first
    function byId(args) {
        var r = new Reader(args);
        good();
        r.f64();
        var o = r.options(), cb = r.fn(), c = reason() ? fail(NOT_SUPPORTED, reason()) : checkOptions(o);
        cb.release();
        return c || fail(NOT_SUPPORTED, "in a browser only its own dialog can choose: screen_capture_start_picker");
    }
    function rates(fps) { return fps >= 1 ? { max: Math.ceil(fps) } : undefined; }

    function pick(args) {
        var r = new Reader(args), kinds = r.i32(), o = r.options(), cb = r.fn(), why = reason(), c;
        good();
        if (why) c = fail(NOT_SUPPORTED, why);
        else if (kinds < 0 || kinds > 7) c = fail(INVALID_ARGUMENT, "kinds must be ScreenCaptureKind values added up");
        else c = checkOptions(o);
        if (!c && picking) c = fail(BUSY);
        if (!c && navigator.userActivation && !navigator.userActivation.isActive) c = fail(NEEDS_CLICK);
        if (c) { cb.release(); return c; }

        var cap = new Capture(o, cb), video = { frameRate: rates(o.fps), width: { ideal: 8192 }, height: { ideal: 8192 } }; // never made bigger; without a size Chrome shrinks it to the screen's
        if (pointerChoice()) video.cursor = o.pointer ? "always" : "never";
        // what the dialog shows first; a browser always lets the player choose something else
        var first = kinds & TAB ? "browser" : kinds & WINDOW ? "window" : kinds & MONITOR ? "monitor" : "";
        if (first) video.displaySurface = first;
        var ask = { video: video, audio: false };
        if (kinds && !(kinds & MONITOR)) ask.monitorTypeSurfaces = "exclude";
        if (window.CaptureController && CaptureController.prototype.setFocusBehavior) // Chrome would go to the chosen tab, and the game would stand still
            try { ask.controller = new CaptureController(); ask.controller.setFocusBehavior("no-focus-change"); } catch (e) { delete ask.controller; }
        captures[cap.handle] = cap;
        picking = true;
        var p;
        try { p = navigator.mediaDevices.getDisplayMedia(ask); } catch (e) { p = Promise.reject(e); }
        p.then(function (s) { picking = false; cap.got(s); }, function (e) {
            picking = false;
            var n = e && e.name;
            if (n === "NotAllowedError" || n === "AbortError") cap.refused(CANCELLED);
            else if (n === "InvalidStateError") cap.refused(NEEDS_CLICK);
            else if (n === "NotFoundError") cap.refused(NOT_FOUND, "the browser found nothing to capture");
            else cap.refused(FAILED, String(e && e.message || e));
        });
        return cap.handle;
    }

    // ------------------------------------------------------------------------------------------------ into the game's surface

    var gl = null, checked = false;
    function draw(c, mode) {
        if (!gl) {
            var canvas = document.getElementById("canvas") || document.querySelector("canvas");
            gl = canvas && (canvas.getContext("webgl2") || canvas.getContext("webgl"));
            if (!gl) return fail(NO_GRAPHICS);
        }
        if (mode !== 1) {
            c.texture = null;
            if (!gl.getParameter(gl.FRAMEBUFFER_BINDING) ||
                gl.getFramebufferAttachmentParameter(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0, gl.FRAMEBUFFER_ATTACHMENT_OBJECT_TYPE) !== gl.TEXTURE)
                return fail(NO_GRAPHICS, "no surface is the target");
            c.texture = gl.getFramebufferAttachmentParameter(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0, gl.FRAMEBUFFER_ATTACHMENT_OBJECT_NAME);
        }
        var p = c.region(), from = c.video;
        if (!c.texture || !gl.isTexture(c.texture)) return fail(NO_GRAPHICS, "the surface is gone");
        if (!c.number || !p.w || from.videoWidth !== c.w || from.videoHeight !== c.h) return fail(NO_PICTURE);
        if (p.w !== c.w || p.h !== c.h) { // WebGL can't take a part of a video
            var cv = c.canvas = c.canvas || document.createElement("canvas");
            if (cv.width !== p.w) cv.width = p.w;
            if (cv.height !== p.h) cv.height = p.h;
            cv.getContext("2d", { alpha: false }).drawImage(from, p.x, p.y, p.w, p.h, 0, 0, p.w, p.h);
            from = cv;
        }
        var bound = gl.getParameter(gl.TEXTURE_BINDING_2D), flip = gl.getParameter(gl.UNPACK_FLIP_Y_WEBGL), pre = gl.getParameter(gl.UNPACK_PREMULTIPLY_ALPHA_WEBGL), bad = 0;
        if (!checked) while (gl.getError()) { /* an older error is not ours */ }
        gl.bindTexture(gl.TEXTURE_2D, c.texture);
        gl.pixelStorei(gl.UNPACK_FLIP_Y_WEBGL, false);
        gl.pixelStorei(gl.UNPACK_PREMULTIPLY_ALPHA_WEBGL, false);
        try {
            gl.texSubImage2D(gl.TEXTURE_2D, 0, 0, 0, gl.RGBA, gl.UNSIGNED_BYTE, from);
            if (!checked) bad = gl.getError(); // slow, so only once
        } catch (e) { bad = String(e && e.message || e); }
        gl.pixelStorei(gl.UNPACK_FLIP_Y_WEBGL, flip);
        gl.pixelStorei(gl.UNPACK_PREMULTIPLY_ALPHA_WEBGL, pre);
        gl.bindTexture(gl.TEXTURE_2D, bound);
        if (bad) return fail(FAILED, "WebGL: " + bad);
        checked = true;
        return OK;
    }

    // ------------------------------------------------------------------------------------------------ the functions

    var api = {
        GMScreenCapture_invocation_handler: function (ab, size) {
            if (!queue.length) return 0;
            var u8 = new Uint8Array(ab), pos = 3, n = 0; // an array of packets: tag, how many, the packets
            size = Math.min(size, u8.length);
            while (n < queue.length && n < 65535 && pos + queue[n].length <= size) { u8.set(queue[n], pos); pos += queue[n].length; n++; }
            if (!n) return -(queue[0].length + 3); // the dispatcher makes its buffer larger and asks again
            u8[0] = TAG_ARRAY;
            u8[1] = n & 255;
            u8[2] = n >> 8;
            queue.splice(0, n);
            return pos;
        },
        screen_capture_get_version: function () { return "GMScreenCapture 1.0.0 (browser)"; },
        screen_capture_last_error_code: function () { return code; },
        screen_capture_last_error: function () { return text; },
        screen_capture_is_supported: function () { good(); var r = reason(); if (r) fail(NOT_SUPPORTED, r); return r ? 0 : 1; },
        screen_capture_supports: function (f) {
            good();
            if (!(f >= 0 && f <= 5)) { fail(INVALID_ARGUMENT, "there is no such feature"); return 0; }
            var why = reason();
            if (!why && f === 2) return 1;
            if (!why && f === 3) { if (pointerChoice()) return 1; why = "this browser always decides about the pointer itself"; }
            fail(NOT_SUPPORTED, why || (f < 2 ? "in a browser only its own dialog can choose: screen_capture_start_picker" : f === 4 ? "browsers give no bright colours" : "a browser doesn't tell when a window is minimised"));
            return 0;
        },
        screen_capture_get_backend: function () { return reason() ? 0 : BACKEND_BROWSER; },
        screen_capture_get_permission: function () { return reason() ? PERMISSION_NOT_SUPPORTED : ASKS_EACH_TIME; },
        screen_capture_request_permission: function () { return api.screen_capture_get_permission(); },
        screen_capture_get_monitors: function (ab, size) { return nothing(ab, size); },
        screen_capture_get_windows: function (own, ab, size) { return nothing(ab, size); },
        screen_capture_start_monitor: function (ab) { return byId(ab); },
        screen_capture_start_window: function (ab) { return byId(ab); },
        screen_capture_start_picker: function (ab) { return pick(ab); },
        screen_capture_stop: function (h) { var c = find(h); if (!c) return code; c.close(); return OK; },
        screen_capture_shutdown: function () { Object.keys(captures).forEach(function (h) { captures[h].close(); }); return OK; },
        screen_capture_get_state: function (h) { var c = captures[h]; return c ? c.state : CLOSED; },
        screen_capture_get_width: function (h) { var c = find(h); return c ? c.region().w : 0; },
        screen_capture_get_height: function (h) { var c = find(h); return c ? c.region().h : 0; },
        screen_capture_get_info: function (h, ab, size) {
            var c = find(h), error = code, z = c || new Capture({ w: 0, h: 0 }, null), p = z.region(), t = now();
            if (!c) next--;
            while (z.times.length && t - z.times[0] > 1000) z.times.shift();
            return answer(ab, size, function (w) {
                w.i32(error); w.i32(c ? c.state : CLOSED); w.i32(z.kind); w.str(z.name);
                w.i32(z.w); w.i32(z.h); w.i32(p.x); w.i32(p.y); w.i32(p.w); w.i32(p.h);
                w.u8(0); w.f64(z.number); w.f64(z.shown); w.f64(Math.max(0, z.number - z.shown)); w.f64(z.times.length);
                w.f64(z.ms); w.f64(0); w.u8(0);
            });
        },
        screen_capture_set_region: function (h, x, y, w, hh) {
            var c = find(h), far = 1 << 20;
            if (!c) return code;
            if (!(Math.abs(x) <= far && Math.abs(y) <= far && w >= 0 && hh >= 0 && w <= far && hh <= far)) return fail(INVALID_ARGUMENT, "the region is out of range");
            c.o.x = x | 0; c.o.y = y | 0; c.o.w = w | 0; c.o.h = hh | 0;
            return OK;
        },
        screen_capture_set_max_fps: function (h, fps) {
            var c = find(h);
            if (!c) return code;
            if (!(fps >= 0 && fps <= 1000)) return fail(INVALID_ARGUMENT, "max_fps must be from 0 to 1000");
            c.o.fps = fps;
            c.due = 0;
            change(c);
            return OK;
        },
        screen_capture_set_pointer: function (h, on) {
            var c = find(h);
            if (!c) return code;
            if (c.o.pointer === !!on) return OK;
            if (!pointerChoice()) return fail(NOT_SUPPORTED, "this browser always decides about the pointer itself");
            c.o.pointer = !!on;
            change(c);
            return OK;
        },
        __screen_capture_set_graphics: function () { return OK; },
        __screen_capture_poll: function (h, again) {
            var c = find(h), t = now();
            if (!c) return code;
            if (!c.number) return 0;
            var p = c.region(), d = c.part;
            if (!p.w) return 0;
            if (again || !d || d.x !== p.x || d.y !== p.y || d.w !== p.w || d.h !== p.h) return 1;
            if (c.number === c.drawn) return 0;
            if (c.o.fps > 0) {
                if (t < c.due - 1) return 0;
                var step = 1000 / c.o.fps;
                c.due = c.due + step < t ? t + step : c.due + step;
            }
            return 1;
        },
        __screen_capture_is_hdr: function (h) { find(h); return 0; },
        __screen_capture_draw_target: function (h, mode) {
            var c = find(h), t = now();
            if (!c) return code;
            var r = draw(c, mode);
            if (r) return r;
            c.ms = c.shown < 1 ? now() - t : c.ms + (now() - t - c.ms) * 0.05;
            if (c.number !== c.drawn) {
                c.shown++;
                c.times.push(t);
                while (t - c.times[0] > 1000) c.times.shift();
            }
            c.drawn = c.number;
            c.part = c.region();
            return OK;
        }
    };
    function change(c) {
        if (!c.track || !c.track.applyConstraints) return;
        var v = { frameRate: rates(c.o.fps) };
        if (pointerChoice()) v.cursor = c.o.pointer ? "always" : "never";
        c.track.applyConstraints(v).catch(function () { /* it stays as it was */ });
    }
    function nothing(ab, size) {
        fail(NOT_SUPPORTED, reason() || "in a browser only its own dialog can choose: screen_capture_start_picker");
        return answer(ab, size, function (w) { w.i32(NOT_SUPPORTED); w.i32(0); w.i32(0); });
    }

    // The names GameMaker calls (externalName in GMScreenCapture.yy)
    Object.keys(api).forEach(function (k) { window["__EXT_NATIVE__" + k] = api[k]; });
})();
