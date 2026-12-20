// The GML functions (declarations generated from spec.gmidl in code_gen/native). The work is in core/ and platform/.
#include "GMScreenCapture_native.h"
#include "gsc_core.h"

#include <cmath>

using gm::wire::GMFunction;
using gm_structs::ScreenCaptureEvent;
using gm_structs::ScreenCaptureOptions;
using std::int32_t;

// What fits in the 64 KB the list of windows comes back in (tools/patch_callbacks_web.py makes the room)
static constexpr size_t MaxWindows = 1000, MaxBytes = 63000, MaxTitle = 400, MaxApp = 100;

static std::string shorter(std::string s, size_t n) {
    if (s.size() <= n) return s;
    while (n > 0 && ((unsigned char)s[n] & 0xC0) == 0x80) n--;  // never cut a letter of UTF-8
    s.resize(n);
    return s;
}
static std::function<void(const ScreenCaptureEvent&)> caller(const GMFunction& f) {
    return [f](const ScreenCaptureEvent& e) { f.call(e); };
}

std::string screen_capture_get_version() { return gsc::version(); }
int32_t screen_capture_last_error_code() { return gsc::last_code(); }
std::string screen_capture_last_error() { return gsc::last_text(); }
bool screen_capture_is_supported() {
    gsc::ok();
    return gsc::plat::backend() != gsc::Backend::None;
}
bool screen_capture_supports(int32_t feature) {
    gsc::ok();
    if (feature < 0 || feature > (int)gsc::Feature::WindowState) {
        gsc::fail(gsc::Error::InvalidArgument, "unknown ScreenCaptureFeature " + std::to_string(feature));
        return false;
    }
    return gsc::plat::supports((gsc::Feature)feature);
}
int32_t screen_capture_get_backend() { return (int32_t)gsc::plat::backend(); }
int32_t screen_capture_get_permission() { return (int32_t)gsc::plat::permission(); }
int32_t screen_capture_request_permission() { return (int32_t)gsc::plat::request_permission(); }

gm_structs::ScreenCaptureMonitorList screen_capture_get_monitors() {
    gsc::ok();
    gm_structs::ScreenCaptureMonitorList g{};
    g.error = gsc::plat::supports(gsc::Feature::Monitors) ? gsc::plat::monitors(g.monitors) : gsc::last_code();
    if (g.monitors.size() > 32) g.monitors.resize(32);
    for (auto& m : g.monitors) m.name = shorter(m.name, 150);
    g.count = (int32_t)g.monitors.size();
    return g;
}
gm_structs::ScreenCaptureWindowList screen_capture_get_windows(bool with_own) {
    gsc::ok();
    gm_structs::ScreenCaptureWindowList g{};
    g.error = gsc::plat::supports(gsc::Feature::Windows) ? gsc::plat::windows(with_own, g.windows) : gsc::last_code();
    if (g.windows.size() > MaxWindows) g.windows.resize(MaxWindows);
    size_t bytes = 0, n = 0;
    for (auto& w : g.windows) {
        w.title = shorter(w.title, MaxTitle);
        w.app = shorter(w.app, MaxApp);
        bytes += w.title.size() + w.app.size() + 48;
        if (bytes > MaxBytes) break;
        n++;
    }
    g.windows.resize(n);
    g.count = (int32_t)n;
    return g;
}

int32_t screen_capture_start_monitor(double id, const std::optional<ScreenCaptureOptions>& options, const GMFunction& callback) {
    return gsc::start([id](auto feed, auto& o, auto& out) { return gsc::plat::supports(gsc::Feature::Monitors) ? gsc::plat::start_monitor(id, o, feed, out) : gsc::last_code(); },
                      options, caller(callback));
}
int32_t screen_capture_start_window(double id, const std::optional<ScreenCaptureOptions>& options, const GMFunction& callback) {
    return gsc::start([id](auto feed, auto& o, auto& out) { return gsc::plat::supports(gsc::Feature::Windows) ? gsc::plat::start_window(id, o, feed, out) : gsc::last_code(); },
                      options, caller(callback));
}
int32_t screen_capture_start_picker(int32_t kinds, const std::optional<ScreenCaptureOptions>& options, const GMFunction& callback) {
    return gsc::start([kinds](auto feed, auto& o, auto& out) {
            if (kinds < 0 || kinds > 7) return gsc::fail(gsc::Error::InvalidArgument, "kinds must be ScreenCaptureKind values added up");
            return gsc::plat::supports(gsc::Feature::Picker) ? gsc::plat::start_picker(kinds, o, feed, out) : gsc::last_code();
        }, options, caller(callback));
}
int32_t screen_capture_stop(int32_t capture) { return gsc::stop(capture); }
void screen_capture_shutdown() { gsc::shutdown(); }

int32_t screen_capture_get_state(int32_t capture) { return gsc::state(capture); }
int32_t screen_capture_get_width(int32_t capture) { return gsc::size(capture, false); }
int32_t screen_capture_get_height(int32_t capture) { return gsc::size(capture, true); }
gm_structs::ScreenCaptureInfo screen_capture_get_info(int32_t capture) { return gsc::info(capture); }
int32_t screen_capture_set_region(int32_t capture, int32_t x, int32_t y, int32_t width, int32_t height) { return gsc::set_region(capture, {x, y, width, height}); }
int32_t screen_capture_set_max_fps(int32_t capture, double max_fps) { return gsc::set_max_fps(capture, max_fps); }
int32_t screen_capture_set_pointer(int32_t capture, bool visible) { return gsc::set_pointer(capture, visible); }

int32_t __screen_capture_set_graphics(double device, double context) {
    gsc::ok();
    return gsc::plat::set_graphics(device, context);
}
int32_t __screen_capture_poll(int32_t capture, bool again) { return gsc::poll(capture, again); }
int32_t __screen_capture_is_hdr(int32_t capture) { return gsc::is_hdr(capture); }
int32_t __screen_capture_draw_target(int32_t capture, int32_t) { return gsc::draw(capture); }
