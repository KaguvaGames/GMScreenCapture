// The engine: handles, options, the rate limit, the numbers. The same on every system.
#include "gsc_core.h"

#include <algorithm>
#include <cmath>
#include <deque>
#include <map>

namespace gsc {
namespace {

struct Capture {
    FeedPtr feed;
    SourcePtr source;
    Options options;
    int w = 0, h = 0;          // the current picture
    uint64_t number = 0, drawn = 0;
    Rect drawn_part;
    double due = 0;            // when the next picture may be shown
    double shown = 0;
    double polled_ms = 0, game_ms = 0;
    std::deque<double> times;  // of the pictures shown in the last second
    Rect part() const { return part_of(options.region, w, h); }
};

// Only the game's thread uses these
std::map<int, Capture>& all() {
    static auto* m = new std::map<int, Capture>;
    return *m;
}
int g_next = 1;

thread_local Error t_code = Error::Ok;
thread_local std::string t_text;

const char* words(Error e) {
    switch (e) {
        case Error::Ok: return "";
        case Error::NotSupported: return "screens and windows can't be captured on this system";
        case Error::InvalidArgument: return "a value is out of range";
        case Error::InvalidHandle: return "there is no such capture";
        case Error::PermissionNeeded: return "the player must allow screen recording in the system's settings";
        case Error::Cancelled: return "nothing was picked";
        case Error::NotFound: return "there is no such monitor or window";
        case Error::Busy: return "the system's picker is already open";
        case Error::NeedsClick: return "a browser only asks right after a click";
        case Error::NoGraphics: return "the game's graphics device was not found";
        case Error::NoPicture: return "no picture has arrived yet";
        default: return "the system refused";
    }
}

Capture* find(int handle) {
    auto it = all().find(handle);
    if (it == all().end()) {
        fail(Error::InvalidHandle);
        return nullptr;
    }
    return &it->second;
}

bool good_region(const Rect& r) {
    constexpr int Far = 1 << 20;
    return std::abs((long long)r.x) <= Far && std::abs((long long)r.y) <= Far && r.w >= 0 && r.h >= 0 && r.w <= Far && r.h <= Far;
}
bool good_fps(double f) { return std::isfinite(f) && f >= 0 && f <= 1000; }

void take(Capture& c) {
    int w = c.w, h = c.h;
    const uint64_t n = c.source->take(w, h);
    if (!n) return;
    c.number = n;
    c.w = w;
    c.h = h;
}

}  // namespace

void ok() {
    t_code = Error::Ok;
    t_text.clear();
}
int fail(Error e, const std::string& text) {
    t_code = e;
    t_text = text.empty() ? words(e) : text;
    return (int)e;
}
int last_code() { return (int)t_code; }
std::string last_text() { return t_text; }
double now_ms() { return std::chrono::duration<double, std::milli>(std::chrono::steady_clock::now().time_since_epoch()).count(); }
std::string version() { return std::string("GMScreenCapture 1.0.0 (") + plat::name() + ")"; }

Rect cut(const Rect& a, const Rect& b) {
    const int l = std::max(a.x, b.x), t = std::max(a.y, b.y), r = std::min(a.x + a.w, b.x + b.w), d = std::min(a.y + a.h, b.y + b.h);
    return r > l && d > t ? Rect{l, t, r - l, d - t} : Rect{};
}
Rect part_of(const Rect& region, int w, int h) { return region.empty() ? Rect{0, 0, w, h} : cut(region, {0, 0, w, h}); }

// ------------------------------------------------------------------------------------------------ Feed

void Feed::send(EventType t, Error e, const std::string& text) {
    if (closed_ || !cb_) return;
    gm_structs::ScreenCaptureEvent g{};
    g.type = t;
    g.capture = handle_;
    g.error = (int32_t)e;
    g.message = text;
    g.width = w_;
    g.height = h_;
    cb_(g);
}
void Feed::picture(int w, int h) {
    std::lock_guard<std::mutex> l(m_);
    if (closed_ || state_ == State::Ended) return;
    pictures_++;
    const bool other = w != w_ || h != h_;
    w_ = w;
    h_ = h;
    if (state_ == State::Starting) {
        state_ = State::Running;
        send(EventType::Started, Error::Ok, "");
    } else if (other)
        send(EventType::Resized, Error::Ok, "");
}
void Feed::spent(double ms) {
    std::lock_guard<std::mutex> l(m_);
    thread_ms_ = pictures_ <= 1 ? ms : thread_ms_ + (ms - thread_ms_) * 0.05;
}
void Feed::minimised(bool on) {
    std::lock_guard<std::mutex> l(m_);
    if (on && state_ == State::Running) {
        state_ = State::Minimised;
        send(EventType::Minimised, Error::Ok, "");
    } else if (!on && state_ == State::Minimised) {
        state_ = State::Running;
        send(EventType::Restored, Error::Ok, "");
    }
}
void Feed::ended(const std::string& why) {
    std::lock_guard<std::mutex> l(m_);
    if (closed_ || state_ == State::Ended) return;
    const bool never = state_ == State::Starting;
    state_ = State::Ended;
    send(never ? EventType::Failed : EventType::Ended, never ? Error::NotFound : Error::Ok, why);
}
void Feed::failed(Error e, const std::string& text) {
    std::lock_guard<std::mutex> l(m_);
    if (closed_ || state_ == State::Ended) return;
    state_ = State::Ended;
    send(EventType::Failed, e, text.empty() ? words(e) : text);
}
void Feed::name(const std::string& n, Kind k) {
    std::lock_guard<std::mutex> l(m_);
    name_ = n;
    kind_ = k;
}
void Feed::close() {
    std::lock_guard<std::mutex> l(m_);
    closed_ = true;
    cb_ = nullptr;
}
bool Feed::over() const {
    std::lock_guard<std::mutex> l(m_);
    return closed_ || state_ == State::Ended;
}
State Feed::state() const {
    std::lock_guard<std::mutex> l(m_);
    return state_;
}
void Feed::fill(gm_structs::ScreenCaptureInfo& out) const {
    std::lock_guard<std::mutex> l(m_);
    out.state = state_;
    out.kind = kind_;
    out.name = name_;
    out.pictures = pictures_;
    out.thread_ms = thread_ms_;
}

// ------------------------------------------------------------------------------------------------ Mailbox

Mailbox::Mailbox(std::function<std::unique_ptr<Picture>()> make) : write_(make()), ready_(make()), read_(make()) {}
void Mailbox::publish() {
    std::lock_guard<std::mutex> l(m_);
    write_->number = ++number_;
    std::swap(write_, ready_);
    fresh_ = true;
}
const Picture* Mailbox::read() {
    std::lock_guard<std::mutex> l(m_);
    if (fresh_) {
        std::swap(read_, ready_);
        fresh_ = false;
    }
    return read_->number ? read_.get() : nullptr;
}

void blend_pointer(Picture& p, int x, int y, int w, int h, const uint32_t* argb, int pitch_px) {
    const Rect r = cut({x, y, w, h}, p.area);
    for (int j = r.y; j < r.y + r.h; j++) {
        uint8_t* d = p.data + (size_t)(j - p.area.y) * p.pitch + (size_t)(r.x - p.area.x) * 4;
        const uint32_t* s = argb + (size_t)(j - y) * pitch_px + (r.x - x);
        for (int i = 0; i < r.w; i++, d += 4, s++) {
            const uint32_t c = *s, a = c >> 24;
            if (!a) continue;
            const uint32_t back = 255 - a;
            for (int k = 0; k < 3; k++) d[p.rgba ? 2 - k : k] = (uint8_t)std::min<uint32_t>(255, ((c >> (8 * k)) & 255) + (d[p.rgba ? 2 - k : k] * back + 127) / 255);
        }
    }
}

// ------------------------------------------------------------------------------------------------ captures

int start(std::function<int(FeedPtr, const Options&, SourcePtr&)> open, const std::optional<gm_structs::ScreenCaptureOptions>& given,
          std::function<void(const gm_structs::ScreenCaptureEvent&)> cb) {
    ok();
    if (plat::backend() == Backend::None) return fail(Error::NotSupported, last_text());
    Options o;
    if (given) {
        o.max_fps = given->max_fps.value_or(0);
        o.pointer = given->pointer.value_or(true);
        o.hdr = given->hdr.value_or(false);
        o.region = {given->region_x.value_or(0), given->region_y.value_or(0), given->region_width.value_or(0), given->region_height.value_or(0)};
    }
    if (!good_fps(o.max_fps)) return fail(Error::InvalidArgument, "max_fps must be from 0 to 1000");
    if (!good_region(o.region)) return fail(Error::InvalidArgument, "the region is out of range");
    if (all().size() >= 64) return fail(Error::Failed, "64 captures are running already");
    if (o.hdr && !plat::supports(Feature::Hdr)) return last_code();
    if (!o.pointer && !plat::supports(Feature::PointerChoice)) return last_code();
    ok();
    Capture c;
    const int handle = g_next++;
    c.feed = std::make_shared<Feed>(handle, std::move(cb));
    c.options = o;
    const int r = open(c.feed, o, c.source);
    if (r != 0) {
        c.feed->close();
        return r;
    }
    all().emplace(handle, std::move(c));
    ok();
    return handle;
}

int stop(int handle) {
    ok();
    Capture* c = find(handle);
    if (!c) return last_code();
    c->feed->close();
    c->source.reset();
    all().erase(handle);
    return 0;
}
void shutdown() {
    for (auto& [h, c] : all()) {
        c.feed->close();
        c.source.reset();
    }
    all().clear();
    plat::shutdown();
}

int state(int handle) {
    const auto it = all().find(handle);
    return (int)(it == all().end() ? State::Closed : it->second.feed->state());
}
int size(int handle, bool height) {
    ok();
    Capture* c = find(handle);
    if (!c) return 0;
    if (!c->number) take(*c);
    const Rect p = c->part();
    return height ? p.h : p.w;
}

gm_structs::ScreenCaptureInfo info(int handle) {
    gm_structs::ScreenCaptureInfo g{};
    ok();
    Capture* c = find(handle);
    g.error = last_code();
    if (!c) return g;
    if (!c->number) take(*c);
    c->feed->fill(g);
    const Rect p = c->part();
    g.source_width = c->w;
    g.source_height = c->h;
    g.x = p.x;
    g.y = p.y;
    g.width = p.w;
    g.height = p.h;
    g.is_hdr = c->source->hdr();
    g.is_gpu = c->source->gpu();
    g.shown = c->shown;
    g.skipped = std::max(0.0, g.pictures - c->shown);
    const double t = now_ms();
    while (!c->times.empty() && t - c->times.front() > 1000) c->times.pop_front();
    g.fps = (double)c->times.size();
    g.game_ms = c->game_ms;
    return g;
}

int set_region(int handle, const Rect& r) {
    ok();
    Capture* c = find(handle);
    if (!c) return last_code();
    if (!good_region(r)) return fail(Error::InvalidArgument, "the region is out of range");
    c->options.region = r;
    c->source->set_region(r);
    return 0;
}
int set_max_fps(int handle, double fps) {
    ok();
    Capture* c = find(handle);
    if (!c) return last_code();
    if (!good_fps(fps)) return fail(Error::InvalidArgument, "max_fps must be from 0 to 1000");
    c->options.max_fps = fps;
    c->due = 0;
    c->source->set_max_fps(fps);
    return 0;
}
int set_pointer(int handle, bool visible) {
    ok();
    Capture* c = find(handle);
    if (!c) return last_code();
    if (c->options.pointer == visible) return 0;
    const int r = c->source->set_pointer(visible);
    if (r == 0) c->options.pointer = visible;
    return r;
}

int poll(int handle, bool again) {
    ok();
    Capture* c = find(handle);
    if (!c) return last_code();
    const double t = now_ms();
    take(*c);
    c->polled_ms = now_ms() - t;
    if (!c->number) return 0;
    const Rect part = c->part();
    if (part.empty() || !c->source->has(part)) return 0;
    if (again || part != c->drawn_part) return 1;
    if (c->number == c->drawn) return 0;
    if (c->options.max_fps > 0) {
        // due a little early is due: the game's own steps are not exact
        if (t < c->due - 1) return 0;
        const double step = 1000 / c->options.max_fps;
        c->due = c->due + step < t ? t + step : c->due + step;
    }
    return 1;
}
int is_hdr(int handle) {
    ok();
    Capture* c = find(handle);
    return c && c->source->hdr() ? 1 : 0;
}
int draw(int handle) {
    ok();
    Capture* c = find(handle);
    if (!c) return last_code();
    if (!c->number) return fail(Error::NoPicture);
    const Rect part = c->part();
    if (part.empty() || !c->source->has(part)) return fail(Error::NoPicture, "the picture doesn't reach into this region");
    const double t = now_ms();
    const int r = c->source->draw(part);
    const double cost = now_ms() - t + c->polled_ms;
    if (r != 0) return r;
    c->game_ms = c->shown < 1 ? cost : c->game_ms + (cost - c->game_ms) * 0.05;
    if (c->number != c->drawn) {
        c->shown++;
        c->times.push_back(t);
        while (t - c->times.front() > 1000) c->times.pop_front();
    }
    c->drawn = c->number;
    c->drawn_part = part;
    return 0;
}

}  // namespace gsc
