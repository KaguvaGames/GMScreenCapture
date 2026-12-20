// Linux. On an X11 desktop everything goes through libxcb: the Composite extension keeps a picture of each window, Damage says when it
// changed, MIT-SHM copies it into memory this process shares with the X server. On Wayland no program may look at the others: there the
// desktop's own dialog chooses (gsc_linux_portal.cpp).
// The requests of the extensions are written by hand: their libraries are not on every computer, the extensions are in every X server.
#include "gsc_linux.h"

#include <poll.h>
#include <sys/eventfd.h>
#include <sys/ipc.h>
#include <sys/shm.h>
#include <sys/uio.h>
#include <unistd.h>
#include <xcb/xcb.h>
#include <xcb/xcbext.h>

#include <algorithm>
#include <cerrno>
#include <cmath>
#include <cstdlib>
#include <cstring>
#include <map>
#include <thread>

namespace gsc::lin {

// ------------------------------------------------------------------------------------------------ drawing

MemorySource::~MemorySource() { gl::delete_texture(tex_); }
uint64_t MemorySource::take(int& w, int& h) {
    now_ = box_->read();
    if (!now_) return 0;
    w = now_->w;
    h = now_->h;
    return now_->number;
}
bool MemorySource::has(const Rect& part) const { return now_ && now_->area.holds(part); }
int MemorySource::draw(const Rect& part) {
    if (!has(part)) return fail(Error::NoPicture);
    const uint8_t* from = now_->data + (size_t)(part.y - now_->area.y) * now_->pitch + (size_t)(part.x - now_->area.x) * 4;
    const int r = gl::upload(tex_, part.w, part.h, from, now_->rgba ? GL_RGBA : GL_BGRA, now_->pitch);
    return r ? r : gl::blit(tex_, {0, 0, part.w, part.h});
}

namespace {

// ------------------------------------------------------------------------------------------------ X

template <class T>
struct Free {
    void operator()(T* p) const { std::free(p); }
};
template <class T>
using Reply = std::unique_ptr<T, Free<T>>;
using Bytes = Reply<uint8_t>;

uint32_t u32(const uint8_t* p) {
    uint32_t v;
    std::memcpy(&v, p, 4);
    return v;
}
uint16_t u16(const uint8_t* p) {
    uint16_t v;
    std::memcpy(&v, p, 2);
    return v;
}
int16_t i16(const uint8_t* p) { return (int16_t)u16(p); }

xcb_extension_t g_shm = {"MIT-SHM", 0}, g_composite = {"Composite", 0}, g_damage = {"DAMAGE", 0}, g_fixes = {"XFIXES", 0}, g_randr = {"RANDR", 0}, g_res = {"X-Resource", 0};

// A connection to the X server. The lists have one, each capture has its own
struct X {
    xcb_connection_t* c = nullptr;
    xcb_window_t root = 0;
    std::map<std::string, xcb_atom_t> atoms;

    bool open() {
        int screen = 0;
        c = xcb_connect(nullptr, &screen);
        if (xcb_connection_has_error(c)) {
            xcb_disconnect(c);
            c = nullptr;
            return false;
        }
        auto it = xcb_setup_roots_iterator(xcb_get_setup(c));
        for (; screen > 0 && it.rem > 1; screen--) xcb_screen_next(&it);
        root = it.data->root;
        return true;
    }
    ~X() {
        if (c) xcb_disconnect(c);
    }
    bool dead() const { return !c || xcb_connection_has_error(c) != 0; }

    xcb_atom_t atom(const char* name) {
        const auto it = atoms.find(name);
        if (it != atoms.end()) return it->second;
        Reply<xcb_intern_atom_reply_t> r(xcb_intern_atom_reply(c, xcb_intern_atom(c, 0, (uint16_t)std::strlen(name), name), nullptr));
        return atoms[name] = r ? r->atom : 0;
    }
    // A request of an extension. `data` starts with the four bytes xcb fills in
    unsigned send(xcb_extension_t* ext, uint8_t opcode, void* data, size_t size, bool reply, bool checked = false) {
        iovec parts[4]{};  // libxcb uses the two before the first for its own header
        parts[2].iov_base = data;
        parts[2].iov_len = size;
        xcb_protocol_request_t p{};
        p.count = 1;
        p.ext = ext;
        p.opcode = opcode;
        p.isvoid = !reply;
        return xcb_send_request(c, reply || checked ? (int)XCB_REQUEST_CHECKED : 0, parts + 2, &p);
    }
    Bytes receive(unsigned seq) {
        xcb_generic_error_t* err = nullptr;
        auto* r = static_cast<uint8_t*>(xcb_wait_for_reply(c, seq, &err));
        std::free(err);
        return Bytes(r);
    }
    bool good(unsigned seq) {
        Reply<xcb_generic_error_t> e(xcb_request_check(c, xcb_void_cookie_t{seq}));
        return !e && !dead();
    }
    // Is the extension there, in this version or newer? Servers also want to be told the version before anything else
    bool has(xcb_extension_t* ext, uint32_t major, uint32_t minor) {
        const auto* e = xcb_get_extension_data(c, ext);
        if (!e || !e->present) return false;
        uint32_t req[3] = {0, major, minor};
        if (ext == &g_shm) return (bool)receive(send(ext, 0, req, 4, true));
        const Bytes r = receive(send(ext, 0, req, sizeof(req), true));
        return r && (u32(r.get() + 8) > major || (u32(r.get() + 8) == major && u32(r.get() + 12) >= minor));
    }
    int first_event(xcb_extension_t* ext) {
        const auto* e = xcb_get_extension_data(c, ext);
        return e && e->present ? e->first_event : 1000;
    }
};

struct Property {
    Reply<xcb_get_property_reply_t> r;
    int bytes() const { return r ? xcb_get_property_value_length(r.get()) : 0; }
    size_t count() const { return r && r->format == 32 ? (size_t)bytes() / 4 : 0; }
    uint32_t operator[](size_t i) const { return static_cast<const uint32_t*>(xcb_get_property_value(r.get()))[i]; }
    std::string text() const { return r && r->format == 8 ? std::string(static_cast<const char*>(xcb_get_property_value(r.get())), (size_t)bytes()) : std::string(); }
    bool has(uint32_t v) const {
        for (size_t i = 0; i < count(); i++)
            if ((*this)[i] == v) return true;
        return false;
    }
};
Property property(X& x, xcb_window_t w, const char* name) {
    return {Reply<xcb_get_property_reply_t>(xcb_get_property_reply(x.c, xcb_get_property(x.c, 0, w, x.atom(name), XCB_GET_PROPERTY_TYPE_ANY, 0, 4096), nullptr))};
}

// The lists' connection. Only the game's thread uses it
X* display() {
    static auto* x = new X;  // never closed: the process ends with it
    if (!x->c && !x->open()) return nullptr;
    return x->dead() ? nullptr : x;
}
bool wayland() {
    static const bool yes = [] {
        // XWayland has an extension of that name since 23.1; the session's own word covers the older ones
        X* x = display();
        Reply<xcb_query_extension_reply_t> q(x ? xcb_query_extension_reply(x->c, xcb_query_extension(x->c, 8, "XWAYLAND"), nullptr) : nullptr);
        const char *wl = std::getenv("WAYLAND_DISPLAY"), *type = std::getenv("XDG_SESSION_TYPE");
        return !x || (q && q->present) || (wl && *wl) || (type && std::string(type) == "wayland");
    }();
    return yes;
}

// Whose window is it? GameMaker's runner sets no _NET_WM_PID, so the X server itself is asked (X-Resource 1.2, QueryClientIds)
long pid_of(X& x, xcb_window_t w) {
    const Property p = property(x, w, "_NET_WM_PID");
    if (p.count() > 0) return (long)p[0];
    const auto* e = xcb_get_extension_data(x.c, &g_res);
    if (!e || !e->present) return 0;
    uint32_t req[4] = {0, 1, w, 2};
    const Bytes r = x.receive(x.send(&g_res, 4, req, sizeof(req), true));
    // the reply: a head of 32 bytes, then client, mask, length in bytes, value
    return r && u32(r.get() + 8) >= 1 && u32(r.get() + 4) >= 4 && (u32(r.get() + 36) & 2) && u32(r.get() + 40) >= 4 ? (long)u32(r.get() + 44) : 0;
}

// A window's inside, as its picture shows it: without the title bar of the desktop, without the shadow a program draws itself
struct Shape {
    bool ok = false, viewable = false, iconic = false;
    int x = 0, y = 0, w = 0, h = 0;  // on the desktop
    int ox = 0, oy = 0;              // where it begins in the window's own picture
    int depth = 0;
};
Shape shape_of(X& x, xcb_window_t w) {
    Shape s;
    const auto g = xcb_get_geometry(x.c, w);
    const auto a = xcb_get_window_attributes(x.c, w);
    const auto t = xcb_translate_coordinates(x.c, w, x.root, 0, 0);
    Reply<xcb_get_geometry_reply_t> gr(xcb_get_geometry_reply(x.c, g, nullptr));
    Reply<xcb_get_window_attributes_reply_t> ar(xcb_get_window_attributes_reply(x.c, a, nullptr));
    Reply<xcb_translate_coordinates_reply_t> tr(xcb_translate_coordinates_reply(x.c, t, nullptr));
    if (!gr || !ar || !tr) return s;
    s.ok = true;
    s.depth = gr->depth;
    s.viewable = ar->map_state == XCB_MAP_STATE_VIEWABLE;
    int l = 0, r = 0, u = 0, d = 0;
    const Property e = property(x, w, "_GTK_FRAME_EXTENTS");
    if (e.count() >= 4) l = (int)e[0], r = (int)e[1], u = (int)e[2], d = (int)e[3];
    if (l < 0 || r < 0 || u < 0 || d < 0 || l + r >= gr->width || u + d >= gr->height) l = r = u = d = 0;
    s.x = tr->dst_x + l;
    s.y = tr->dst_y + u;
    s.w = gr->width - l - r;
    s.h = gr->height - u - d;
    s.ox = gr->border_width + l;
    s.oy = gr->border_width + u;
    const Property state = property(x, w, "WM_STATE");
    s.iconic = (state.count() > 0 && state[0] == 3) || property(x, w, "_NET_WM_STATE").has(x.atom("_NET_WM_STATE_HIDDEN"));
    return s;
}

struct Screen {
    xcb_atom_t id = 0;
    int x = 0, y = 0, w = 0, h = 0;
    bool primary = false;
    std::vector<uint32_t> outputs;
};
std::vector<Screen> screens(X& x) {
    std::vector<Screen> out;
    static const bool randr = x.has(&g_randr, 1, 5);
    if (randr) {
        uint32_t req[3] = {0, x.root, 1};
        const Bytes r = x.receive(x.send(&g_randr, 42, req, sizeof(req), true));
        if (r) {
            const uint32_t n = u32(r.get() + 12);
            const uint8_t *p = r.get() + 32, *end = p + (size_t)u32(r.get() + 4) * 4;
            for (uint32_t i = 0; i < n && p + 24 <= end; i++) {
                Screen s;
                s.id = u32(p);
                s.primary = p[4] != 0;
                const int k = u16(p + 6);
                s.x = i16(p + 8);
                s.y = i16(p + 10);
                s.w = u16(p + 12);
                s.h = u16(p + 14);
                p += 24;
                for (int j = 0; j < k && p + 4 <= end; j++, p += 4) s.outputs.push_back(u32(p));
                if (s.w > 0 && s.h > 0) out.push_back(std::move(s));
            }
        }
    }
    if (out.empty()) {
        Reply<xcb_get_geometry_reply_t> g(xcb_get_geometry_reply(x.c, xcb_get_geometry(x.c, x.root), nullptr));
        if (g) {
            Screen s;
            s.id = 1;
            s.w = g->width;
            s.h = g->height;
            out.push_back(s);
        }
    }
    if (!out.empty() && std::none_of(out.begin(), out.end(), [](const Screen& s) { return s.primary; })) out[0].primary = true;
    return out;
}
// Refresh rates need the long way: output -> crtc -> mode
double rate_of(X& x, uint32_t output) {
    uint32_t req[3] = {0, x.root, 0};
    const Bytes res = x.receive(x.send(&g_randr, 25, req, 8, true));
    if (!res) return 0;
    uint32_t oreq[3] = {0, output, u32(res.get() + 12)};
    const Bytes o = x.receive(x.send(&g_randr, 9, oreq, sizeof(oreq), true));
    if (!o || !u32(o.get() + 12)) return 0;
    uint32_t creq[3] = {0, u32(o.get() + 12), u32(res.get() + 12)};
    const Bytes c = x.receive(x.send(&g_randr, 20, creq, sizeof(creq), true));
    if (!c) return 0;
    const uint32_t mode = u32(c.get() + 20);
    const int crtcs = u16(res.get() + 16), outputs = u16(res.get() + 18), modes = u16(res.get() + 20);
    const uint8_t *m = res.get() + 32 + (size_t)(crtcs + outputs) * 4, *end = res.get() + 32 + (size_t)u32(res.get() + 4) * 4;
    for (int i = 0; i < modes && m + 32 <= end; i++, m += 32) {
        const double total = (double)u16(m + 16) * u16(m + 24);
        if (u32(m) == mode && total > 0) return std::round(u32(m + 8) / total * 100) / 100;
    }
    return 0;
}

// ------------------------------------------------------------------------------------------------ one capture

// A picture in memory the X server writes into
struct ShmPicture : Picture {
    ShmPicture(X& xx, const bool& yes) : x(xx), shm(yes) {}
    ~ShmPicture() override { drop(); }
    void drop() {
        if (at) shmdt(at);
        at = nullptr;
        have = 0;
    }
    bool room(size_t bytes) override {
        if (shm && have < bytes) {
            if (at) {
                uint32_t req[2] = {0, seg};
                x.send(&g_shm, 2, req, sizeof(req), false);
            }
            drop();
            const size_t want = bytes + bytes / 8;
            const int id = shmget(IPC_PRIVATE, want, IPC_CREAT | 0600);
            if (id >= 0) {
                void* p = shmat(id, nullptr, 0);
                seg = xcb_generate_id(x.c);
                uint32_t req[4] = {0, seg, (uint32_t)id, 0};
                const bool attached = p != (void*)-1 && x.good(x.send(&g_shm, 1, req, sizeof(req), false, true));
                shmctl(id, IPC_RMID, nullptr);  // it goes away with the last one who uses it
                if (attached) {
                    at = p;
                    have = want;
                } else if (p != (void*)-1)
                    shmdt(p);
            }
        }
        if (!at) return Picture::room(bytes);
        data = static_cast<uint8_t*>(at);
        return true;
    }
    X& x;
    const bool& shm;
    void* at = nullptr;
    size_t have = 0;
    uint32_t seg = 0;
};

class XCapture {
public:
    XCapture(xcb_window_t window, const Screen* screen, const Options& o, FeedPtr feed)
        : feed_(std::move(feed)), window_(window), region_(o.region), pointer_(o.pointer), fps_(o.max_fps) {
        if (screen) screen_ = *screen;
    }
    ~XCapture() {
        stop_ = true;
        wake();
        if (thread_.joinable()) thread_.join();
        if (wake_ >= 0) close(wake_);
    }
    int start() {
        if (!x_.open()) return fail(Error::Failed, "the X server does not answer");
        shm_ = x_.has(&g_shm, 1, 1);
        damage_ = x_.has(&g_damage, 1, 1);
        fixes_ = x_.has(&g_fixes, 2, 0);
        if (window_ && !x_.has(&g_composite, 0, 2)) return fail(Error::NotSupported, "the X server has no Composite extension");
        wake_ = eventfd(0, EFD_CLOEXEC | EFD_NONBLOCK);
        box_ = std::make_shared<Mailbox>([this] { return std::make_unique<ShmPicture>(x_, shm_); });
        thread_ = std::thread([this] { run(); });
        return 0;
    }
    std::shared_ptr<Mailbox> box() { return box_; }
    void set_region(const Rect& r) {
        {
            std::lock_guard<std::mutex> l(m_);
            region_ = r;
        }
        wake();
    }
    void set_fps(double f) {
        fps_ = f;
        wake();
    }
    void set_pointer(bool on) {
        pointer_ = on;
        wake();
    }

private:
    void wake() {
        const uint64_t one = 1;
        if (wake_ >= 0 && write(wake_, &one, sizeof one) < 0) return;
    }

    void run() {
        const xcb_drawable_t what = window_ ? window_ : x_.root;
        if (window_) {
            const uint32_t mask = XCB_EVENT_MASK_STRUCTURE_NOTIFY | XCB_EVENT_MASK_PROPERTY_CHANGE;
            xcb_change_window_attributes(x_.c, window_, XCB_CW_EVENT_MASK, &mask);
            uint32_t req[3] = {0, window_, 0};  // automatic: the X server goes on drawing it
            x_.send(&g_composite, 1, req, sizeof(req), false);
        }
        uint32_t damage = 0;
        if (damage_) {
            damage = xcb_generate_id(x_.c);
            uint32_t req[4] = {0, damage, what, 3};  // one event, then silence until the damage is taken back
            x_.send(&g_damage, 1, req, sizeof(req), false);
        }
        if (fixes_) {
            uint32_t req[3] = {0, x_.root, 1};
            x_.send(&g_fixes, 3, req, sizeof(req), false);
        }
        const int on_damage = x_.first_event(&g_damage), on_cursor = x_.first_event(&g_fixes) + 1;
        double refresh = 60;
        for (const auto& s : screens(x_))
            for (const uint32_t o : s.outputs) refresh = std::max(refresh, rate_of(x_, o));
        refresh = std::min(refresh, 240.0);

        bool dirty = true, look = true;
        double due = 0, checked = 0, full = 0, pointed = 0;
        while (!stop_ && !x_.dead()) {
            while (xcb_generic_event_t* raw = xcb_poll_for_event(x_.c)) {
                Reply<xcb_generic_event_t> ev(raw);
                const int type = raw->response_type & 0x7f;
                if (type == 0) continue;
                if (type == on_damage) dirty = true;
                else if (type == on_cursor) cursor_old_ = dirty = true;
                else if (type == XCB_DESTROY_NOTIFY && reinterpret_cast<xcb_destroy_notify_event_t*>(raw)->window == window_) {
                    feed_->ended("the window was closed");
                    return;
                } else if (window_)
                    look = true;
            }
            const double t = now_ms();
            if (look || t - checked > 500) {
                // the window's size and state, or the monitor's place
                checked = t;
                look = false;
                if (!check(dirty)) return;
            }
            const double f = fps_, step = 1000 / (f > 0 ? std::min(f, refresh) : refresh);
            if (pointer_ && fixes_ && t - pointed >= step - 0.5) {
                pointed = t;
                if (follow()) dirty = true;
            }
            if (asked_.exchange(false)) dirty = true;
            if (t - full > 500) dirty = true;  // what Damage doesn't tell: some drivers draw past it
            if (dirty && t >= due - 0.5 && grabbable_) {
                if (damage_) {
                    uint32_t req[4] = {0, damage, 0, 0};
                    x_.send(&g_damage, 3, req, sizeof(req), false);
                }
                dirty = false;
                full = t;
                due = due + step < t ? t + step : due + step;
                if (!grab(what)) look = true;
                else feed_->spent(now_ms() - t);
            }
            xcb_flush(x_.c);
            double next = std::min(checked + 500, full + 500);
            if (dirty && grabbable_) next = std::min(next, due);
            if (pointer_ && fixes_) next = std::min(next, pointed + step);
            pollfd fds[2] = {{wake_, POLLIN, 0}, {xcb_get_file_descriptor(x_.c), POLLIN, 0}};
            timespec wait{};
            const double ms = std::clamp(next - now_ms(), 0.0, 500.0);
            wait.tv_nsec = (long)(ms * 1e6) % 1000000000L;
            wait.tv_sec = (time_t)(ms / 1000);
            if (ppoll(fds, 2, &wait, nullptr) < 0 && errno != EINTR) break;
            if (fds[0].revents) {
                uint64_t n;
                if (read(wake_, &n, sizeof n) > 0) asked_ = true;
            }
        }
        if (!stop_) feed_->ended("the X server went away");
    }

    // false: it is over
    bool check(bool& dirty) {
        if (!window_) {
            for (const auto& s : screens(x_)) {
                if (s.id != screen_.id) continue;
                if (s.x != screen_.x || s.y != screen_.y || s.w != screen_.w || s.h != screen_.h || !grabbable_) dirty = true;
                screen_ = s;
                shape_ = {};
                shape_.x = shape_.ox = s.x;
                shape_.y = shape_.oy = s.y;
                shape_.w = s.w;
                shape_.h = s.h;
                grabbable_ = true;
                return true;
            }
            feed_->ended("the monitor was unplugged");
            return false;
        }
        const Shape s = shape_of(x_, window_);
        if (!s.ok) {
            if (x_.dead()) return true;
            feed_->ended("the window was closed");
            return false;
        }
        const bool resized = s.w != shape_.w || s.h != shape_.h || s.ox != shape_.ox || s.oy != shape_.oy;
        const bool appeared = s.viewable && !grabbable_;
        shape_ = s;
        feed_->minimised(s.iconic);
        if (!s.viewable) grabbable_ = false;  // the last picture stays
        else if (resized || appeared || !pixmap_) {
            // each size has its own picture in the X server
            if (pixmap_) xcb_free_pixmap(x_.c, pixmap_);
            const uint32_t id = xcb_generate_id(x_.c);
            uint32_t req[3] = {0, window_, id};
            const bool good = x_.good(x_.send(&g_composite, 6, req, sizeof(req), false, true));
            pixmap_ = good ? id : 0;
            grabbable_ = good;
            dirty = true;
        }
        return true;
    }

    bool grab(xcb_drawable_t what) {
        if (window_) what = pixmap_;
        Rect region;
        {
            std::lock_guard<std::mutex> l(m_);
            region = region_;
        }
        Rect area = part_of(region, shape_.w, shape_.h);
        if (area.empty()) area = {0, 0, 1, 1};  // the region is outside: only the size is news
        Picture& p = box_->write();
        p.w = shape_.w;
        p.h = shape_.h;
        p.area = area;
        p.pitch = area.w * 4;
        p.rgba = false;
        p.room((size_t)p.pitch * area.h);
        auto& s = static_cast<ShmPicture&>(p);
        int depth = 0;
        if (s.at) {
            struct {
                uint32_t head, drawable;
                int16_t x, y;
                uint16_t w, h;
                uint32_t planes;
                uint8_t format, pad[3];
                uint32_t seg, offset;
            } req{0, what, (int16_t)(shape_.ox + area.x), (int16_t)(shape_.oy + area.y), (uint16_t)area.w, (uint16_t)area.h, 0xffffffffu, XCB_IMAGE_FORMAT_Z_PIXMAP, {}, s.seg, 0};
            const Bytes r = x_.receive(x_.send(&g_shm, 4, &req, sizeof(req), true));
            if (!r) return false;
            depth = r.get()[1];
        } else {
            Reply<xcb_get_image_reply_t> r(xcb_get_image_reply(x_.c,
                xcb_get_image(x_.c, XCB_IMAGE_FORMAT_Z_PIXMAP, what, (int16_t)(shape_.ox + area.x), (int16_t)(shape_.oy + area.y), (uint16_t)area.w, (uint16_t)area.h, 0xffffffffu), nullptr));
            if (!r || (size_t)xcb_get_image_data_length(r.get()) < (size_t)p.pitch * area.h) return false;
            std::memcpy(p.data, xcb_get_image_data(r.get()), (size_t)p.pitch * area.h);
            depth = r->depth;
        }
        if (depth == 30) {  // 10 bits a colour
            auto* d = reinterpret_cast<uint32_t*>(p.data);
            for (size_t i = 0, n = (size_t)area.w * area.h; i < n; i++) d[i] = (d[i] >> 22 & 255) << 16 | (d[i] >> 12 & 255) << 8 | (d[i] >> 2 & 255);
        } else if (depth != 24 && depth != 32) {
            feed_->failed(Error::NotSupported, "this screen has " + std::to_string(depth) + " bits a pixel");
            stop_ = true;
            return true;
        }
        if (pointer_ && fixes_) {
            if (cursor_old_ || cursor_.empty()) load_cursor();
            if (!cursor_.empty()) blend_pointer(p, at_x_ - hot_x_ - shape_.x, at_y_ - hot_y_ - shape_.y, cursor_w_, cursor_h_, cursor_.data(), cursor_w_);
        }
        box_->publish();
        feed_->picture(shape_.w, shape_.h);
        return true;
    }

    // The pointer moved: does that change the picture?
    bool follow() {
        Reply<xcb_query_pointer_reply_t> r(xcb_query_pointer_reply(x_.c, xcb_query_pointer(x_.c, x_.root), nullptr));
        if (!r || (r->root_x == at_x_ && r->root_y == at_y_)) return false;
        const Rect all{shape_.x - 128, shape_.y - 128, shape_.w + 256, shape_.h + 256};
        const bool was = all.holds({at_x_, at_y_, 1, 1});
        at_x_ = r->root_x;
        at_y_ = r->root_y;
        return was || all.holds({at_x_, at_y_, 1, 1});
    }
    void load_cursor() {
        uint32_t req[1] = {0};
        const Bytes r = x_.receive(x_.send(&g_fixes, 4, req, sizeof(req), true));
        cursor_old_ = false;
        cursor_.clear();
        if (!r) return;
        cursor_w_ = u16(r.get() + 12);
        cursor_h_ = u16(r.get() + 14);
        hot_x_ = u16(r.get() + 16);
        hot_y_ = u16(r.get() + 18);
        const size_t n = (size_t)cursor_w_ * cursor_h_;
        if (u32(r.get() + 4) < n) return;
        cursor_.resize(n);
        std::memcpy(cursor_.data(), r.get() + 32, n * 4);
    }

    X x_;  // first: the pictures are given back to it
    FeedPtr feed_;
    const xcb_window_t window_;
    Screen screen_;
    Shape shape_;
    uint32_t pixmap_ = 0;
    bool grabbable_ = false, shm_ = false, damage_ = false, fixes_ = false;
    std::mutex m_;
    Rect region_;
    std::atomic<bool> pointer_, stop_{false}, asked_{false};
    std::atomic<double> fps_;
    bool cursor_old_ = true;
    int at_x_ = -100000, at_y_ = -100000, cursor_w_ = 0, cursor_h_ = 0, hot_x_ = 0, hot_y_ = 0;
    std::vector<uint32_t> cursor_;
    int wake_ = -1;
    std::shared_ptr<Mailbox> box_;
    std::thread thread_;
};

class XSource : public MemorySource {
public:
    explicit XSource(std::unique_ptr<XCapture> c) : MemorySource(c->box()), c_(std::move(c)) {}
    ~XSource() override {
        now_ = nullptr;
        box_.reset();  // before the connection goes
        c_.reset();
    }
    void set_region(const Rect& r) override { c_->set_region(r); }
    void set_max_fps(double f) override { c_->set_fps(f); }
    int set_pointer(bool on) override {
        c_->set_pointer(on);
        return 0;
    }

private:
    std::unique_ptr<XCapture> c_;
};

}  // namespace

std::string portal_parent() {
    X* x = display();
    if (!x) return "";
    const Property list = property(*x, x->root, "_NET_CLIENT_LIST");
    for (size_t i = 0; i < list.count(); i++) {
        if (pid_of(*x, list[i]) != (long)getpid()) continue;
        char s[24];
        std::snprintf(s, sizeof s, "x11:%x", list[i]);
        return s;
    }
    return "";
}

}  // namespace gsc::lin

namespace gsc::plat {
using namespace lin;

const char* name() { return "linux"; }
Backend backend() { return wayland() ? Backend::Portal : Backend::X11; }
bool supports(Feature f) {
    if (f == Feature::Hdr) {
        fail(Error::NotSupported, "no bright colours on Linux yet");
        return false;
    }
    if (f == Feature::Picker) return portal_works();
    if (!wayland()) return true;
    if (f == Feature::PointerChoice) {
        if (portal_works() && portal_pointer_choice()) return true;
        if (last_code() == 0) fail(Error::NotSupported, "this desktop's portal always shows the pointer the same way");
        return false;
    }
    fail(Error::NotSupported, "on Wayland only the desktop's own dialog can choose: screen_capture_start_picker");
    return false;
}
Permission permission() { return wayland() ? Permission::AsksEachTime : Permission::NotNeeded; }
Permission request_permission() { return permission(); }

int monitors(std::vector<Monitor>& out) {
    X* x = display();
    if (!x) return fail(Error::Failed, "the X server does not answer");
    for (const auto& s : screens(*x)) {
        Monitor m{};
        m.id = s.id;
        Reply<xcb_get_atom_name_reply_t> n(s.id > 1 ? xcb_get_atom_name_reply(x->c, xcb_get_atom_name(x->c, s.id), nullptr) : nullptr);
        m.name = n ? std::string(xcb_get_atom_name_name(n.get()), (size_t)xcb_get_atom_name_name_length(n.get())) : "Screen";
        m.x = s.x;
        m.y = s.y;
        m.width = s.w;
        m.height = s.h;
        m.scale = 1;
        m.refresh_rate = s.outputs.empty() ? 0 : rate_of(*x, s.outputs[0]);
        m.is_primary = s.primary;
        out.push_back(std::move(m));
    }
    return 0;
}

int windows(bool with_own, std::vector<Window>& out) {
    X* x = display();
    if (!x) return fail(Error::Failed, "the X server does not answer");
    std::vector<xcb_window_t> ids;
    const Property list = property(*x, x->root, "_NET_CLIENT_LIST_STACKING");
    for (size_t i = 0; i < list.count(); i++) ids.push_back(list[i]);
    if (ids.empty()) {  // no window manager that keeps a list
        Reply<xcb_query_tree_reply_t> t(xcb_query_tree_reply(x->c, xcb_query_tree(x->c, x->root), nullptr));
        if (t) ids.assign(xcb_query_tree_children(t.get()), xcb_query_tree_children(t.get()) + xcb_query_tree_children_length(t.get()));
    }
    for (auto it = ids.rbegin(); it != ids.rend(); ++it) {
        const Property type = property(*x, *it, "_NET_WM_WINDOW_TYPE");
        if (type.has(x->atom("_NET_WM_WINDOW_TYPE_DESKTOP")) || type.has(x->atom("_NET_WM_WINDOW_TYPE_DOCK"))) continue;
        const Shape s = shape_of(*x, *it);
        if (!s.ok || s.w < 2 || s.h < 2 || (!s.viewable && !s.iconic)) continue;
        Window w{};
        w.id = *it;
        w.is_own = pid_of(*x, *it) == (long)getpid();
        if (w.is_own && !with_own) continue;
        w.title = property(*x, *it, "_NET_WM_NAME").text();
        if (w.title.empty()) w.title = property(*x, *it, "WM_NAME").text();
        const std::string cls = property(*x, *it, "WM_CLASS").text();  // "instance\0Class\0"
        const size_t zero = cls.find('\0');
        w.app = zero == std::string::npos ? cls : std::string(cls.c_str() + zero + 1);
        w.x = s.x;
        w.y = s.y;
        w.width = s.w;
        w.height = s.h;
        w.is_minimised = s.iconic;
        out.push_back(std::move(w));
    }
    return 0;
}

static int begin(std::unique_ptr<XCapture> c, SourcePtr& out) {
    const int r = c->start();
    if (r == 0) out = std::make_unique<XSource>(std::move(c));
    return r;
}
int start_monitor(double id, const Options& o, const FeedPtr& feed, SourcePtr& out) {
    X* x = display();
    if (!x) return fail(Error::Failed, "the X server does not answer");
    for (const auto& s : screens(*x)) {
        if ((double)s.id != id) continue;
        std::vector<Monitor> all;
        monitors(all);
        for (const auto& m : all)
            if (m.id == id) feed->name(m.name, Kind::Monitor);
        return begin(std::make_unique<XCapture>(0, &s, o, feed), out);
    }
    return fail(Error::NotFound);
}
int start_window(double id, const Options& o, const FeedPtr& feed, SourcePtr& out) {
    X* x = display();
    if (!x) return fail(Error::Failed, "the X server does not answer");
    if (!(id >= 1 && id <= 4294967295.0) || id != std::floor(id)) return fail(Error::NotFound);
    const auto w = (xcb_window_t)id;
    if (w == x->root || !shape_of(*x, w).ok) return fail(Error::NotFound);
    std::string title = property(*x, w, "_NET_WM_NAME").text();
    if (title.empty()) title = property(*x, w, "WM_NAME").text();
    feed->name(title, Kind::Window);
    return begin(std::make_unique<XCapture>(w, nullptr, o, feed), out);
}
int start_picker(int kinds, const Options& o, const FeedPtr& feed, SourcePtr& out) {
    if (portal_open()) return fail(Error::Busy);
    return portal_start(kinds, o, feed, out);
}
int set_graphics(double, double) { return 0; }
void shutdown() {}

}  // namespace gsc::plat
