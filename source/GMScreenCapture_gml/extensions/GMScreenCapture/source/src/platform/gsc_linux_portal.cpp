// Linux: the desktop's own dialog (xdg-desktop-portal, org.freedesktop.portal.ScreenCast). The player picks a monitor or a window there,
// and its pictures come through PipeWire. The only way on Wayland; works on X11 desktops that have a portal too.
// libdbus and libpipewire are opened when they are needed, so a game also starts where they are missing.
#include "gsc_linux.h"

#include <dbus/dbus.h>
#include <dlfcn.h>
#include <pipewire/pipewire.h>
#include <spa/param/video/format-utils.h>
#include <unistd.h>

#include <algorithm>
#include <cstring>
#include <thread>

namespace gsc::lin {
namespace {

// ------------------------------------------------------------------------------------------------ the two libraries

#define DBUS_ALL(F)                                                                                                                     \
    F(threads_init_default) F(error_init) F(error_free) F(bus_get_private) F(bus_get_unique_name) F(bus_add_match)                      \
    F(connection_set_exit_on_disconnect) F(connection_close) F(connection_unref) F(connection_send) F(connection_flush)                 \
    F(connection_send_with_reply_and_block) F(connection_read_write) F(connection_pop_message) F(connection_get_is_connected)           \
    F(message_new_method_call) F(message_unref) F(message_is_signal) F(message_get_path) F(message_iter_init) F(message_iter_init_append) \
    F(message_iter_append_basic) F(message_iter_open_container) F(message_iter_close_container) F(message_iter_get_arg_type)            \
    F(message_iter_get_basic) F(message_iter_next) F(message_iter_recurse)
struct DBus {
#define F(n) decltype(&::dbus_##n) n = nullptr;
    DBUS_ALL(F)
#undef F
    bool ok = false;
};
const DBus& dbus() {
    static const DBus d = [] {
        DBus b;
        void* lib = dlopen("libdbus-1.so.3", RTLD_NOW | RTLD_LOCAL);
        if (!lib) return b;
        b.ok = true;
#define F(n) b.ok = (b.n = reinterpret_cast<decltype(b.n)>(dlsym(lib, "dbus_" #n))) != nullptr && b.ok;
        DBUS_ALL(F)
#undef F
        if (b.ok) b.threads_init_default();
        return b;
    }();
    return d;
}

#define PW_ALL(F)                                                                                                                       \
    F(init) F(thread_loop_new) F(thread_loop_start) F(thread_loop_stop) F(thread_loop_destroy) F(thread_loop_lock) F(thread_loop_unlock) \
    F(thread_loop_get_loop) F(context_new) F(context_connect_fd) F(context_destroy) F(core_disconnect) F(properties_new) F(stream_new)   \
    F(stream_add_listener) F(stream_connect) F(stream_disconnect) F(stream_destroy) F(stream_dequeue_buffer) F(stream_queue_buffer)      \
    F(stream_update_params)
struct Pipe {
#define F(n) decltype(&::pw_##n) n = nullptr;
    PW_ALL(F)
#undef F
    bool ok = false;
};
const Pipe& pw() {
    static const Pipe p = [] {
        Pipe b;
        void* lib = dlopen("libpipewire-0.3.so.0", RTLD_NOW | RTLD_LOCAL);
        if (!lib) return b;
        b.ok = true;
#define F(n) b.ok = (b.n = reinterpret_cast<decltype(b.n)>(dlsym(lib, "pw_" #n))) != nullptr && b.ok;
        PW_ALL(F)
#undef F
        if (b.ok) b.init(nullptr, nullptr);
        return b;
    }();
    return p;
}

// ------------------------------------------------------------------------------------------------ the portal's language

constexpr const char *Bus = "org.freedesktop.portal.Desktop", *Object = "/org/freedesktop/portal/desktop", *Cast = "org.freedesktop.portal.ScreenCast";

struct Unref {
    void operator()(DBusMessage* m) const { dbus().message_unref(m); }
};
using Message = std::unique_ptr<DBusMessage, Unref>;

struct Connection {
    DBusConnection* c = nullptr;
    bool open() {
        DBusError e;
        dbus().error_init(&e);
        c = dbus().bus_get_private(DBUS_BUS_SESSION, &e);
        dbus().error_free(&e);
        if (c) dbus().connection_set_exit_on_disconnect(c, FALSE);
        return c != nullptr;
    }
    ~Connection() {
        if (!c) return;
        dbus().connection_close(c);
        dbus().connection_unref(c);
    }
    // A short question: the portal answers at once, the dialog's answer comes as a signal later
    Message ask(DBusMessage* m, std::string& error) {
        DBusError e;
        dbus().error_init(&e);
        Message q(m), r(dbus().connection_send_with_reply_and_block(c, m, 10000, &e));
        if (!r) error = e.message ? e.message : "no answer";
        dbus().error_free(&e);
        return r;
    }
};

// Writes a{sv}
class Options2 {
public:
    Options2(DBusMessageIter* at) : at_(at) { dbus().message_iter_open_container(at, DBUS_TYPE_ARRAY, "{sv}", &list_); }
    ~Options2() { dbus().message_iter_close_container(at_, &list_); }
    void add(const char* key, const std::string& v) {
        const char* s = v.c_str();
        put(key, DBUS_TYPE_STRING, "s", &s);
    }
    void add(const char* key, uint32_t v) { put(key, DBUS_TYPE_UINT32, "u", &v); }
    void add(const char* key, bool v) {
        const dbus_bool_t b = v;
        put(key, DBUS_TYPE_BOOLEAN, "b", &b);
    }

private:
    void put(const char* key, int type, const char* sig, const void* value) {
        DBusMessageIter e, v;
        dbus().message_iter_open_container(&list_, DBUS_TYPE_DICT_ENTRY, nullptr, &e);
        dbus().message_iter_append_basic(&e, DBUS_TYPE_STRING, &key);
        dbus().message_iter_open_container(&e, DBUS_TYPE_VARIANT, sig, &v);
        dbus().message_iter_append_basic(&v, type, value);
        dbus().message_iter_close_container(&e, &v);
        dbus().message_iter_close_container(&list_, &e);
    }
    DBusMessageIter *at_, list_;
};
// Reads a{sv}: f(key, the value)
template <class F>
void each(DBusMessageIter* dict, F&& f) {
    if (dbus().message_iter_get_arg_type(dict) != DBUS_TYPE_ARRAY) return;
    DBusMessageIter it;
    dbus().message_iter_recurse(dict, &it);
    for (; dbus().message_iter_get_arg_type(&it) == DBUS_TYPE_DICT_ENTRY; dbus().message_iter_next(&it)) {
        DBusMessageIter e, v;
        dbus().message_iter_recurse(&it, &e);
        const char* key = "";
        dbus().message_iter_get_basic(&e, &key);
        if (!dbus().message_iter_next(&e) || dbus().message_iter_get_arg_type(&e) != DBUS_TYPE_VARIANT) continue;
        dbus().message_iter_recurse(&e, &v);
        f(std::string(key), &v);
    }
}
uint32_t number(Connection& c, const char* property) {
    DBusMessage* m = dbus().message_new_method_call(Bus, Object, "org.freedesktop.DBus.Properties", "Get");
    DBusMessageIter i;
    dbus().message_iter_init_append(m, &i);
    dbus().message_iter_append_basic(&i, DBUS_TYPE_STRING, &Cast);
    dbus().message_iter_append_basic(&i, DBUS_TYPE_STRING, &property);
    std::string e;
    const Message r = c.ask(m, e);
    DBusMessageIter a, v;
    uint32_t n = 0;
    if (r && dbus().message_iter_init(r.get(), &a) && dbus().message_iter_get_arg_type(&a) == DBUS_TYPE_VARIANT) {
        dbus().message_iter_recurse(&a, &v);
        if (dbus().message_iter_get_arg_type(&v) == DBUS_TYPE_UINT32) dbus().message_iter_get_basic(&v, &n);
    }
    return n;
}
struct Portal {
    bool works = false;
    std::string why;
    uint32_t sources = 0, cursors = 0;
};
const Portal& portal() {
    static const Portal p = [] {
        Portal o;
        Connection c;
        if (!dbus().ok) o.why = "libdbus is missing";
        else if (!pw().ok) o.why = "PipeWire is missing";
        else if (!c.open()) o.why = "there is no D-Bus session";
        else if (!number(c, "version")) o.why = "this desktop has no portal for screen capture (xdg-desktop-portal)";
        else {
            o.works = true;
            o.sources = number(c, "AvailableSourceTypes");
            o.cursors = number(c, "AvailableCursorModes");
        }
        return o;
    }();
    return p;
}

std::atomic<bool> g_open{false};

// ------------------------------------------------------------------------------------------------ PipeWire

class Stream {
public:
    Stream(FeedPtr feed, std::shared_ptr<Mailbox> box) : feed_(std::move(feed)), box_(std::move(box)) {}
    ~Stream() {
        if (!loop_) return;
        pw().thread_loop_stop(loop_);
        if (stream_) pw().stream_destroy(stream_);
        if (core_) pw().core_disconnect(core_);
        if (context_) pw().context_destroy(context_);
        pw().thread_loop_destroy(loop_);
    }
    // Takes the file descriptor. "" when all is well
    std::string open(int fd, uint32_t node) {
        loop_ = pw().thread_loop_new("gmscreencapture", nullptr);
        if (loop_) context_ = pw().context_new(pw().thread_loop_get_loop(loop_), nullptr, 0);
        if (context_) core_ = pw().context_connect_fd(context_, fd, nullptr, 0);
        else close(fd);
        if (!core_) return "PipeWire does not answer";
        stream_ = pw().stream_new(core_, "GMScreenCapture", pw().properties_new(PW_KEY_MEDIA_TYPE, "Video", PW_KEY_MEDIA_CATEGORY, "Capture", PW_KEY_MEDIA_ROLE, "Screen", nullptr));
        if (!stream_) return "no PipeWire stream";
        static const pw_stream_events events = [] {
            pw_stream_events e{};
            e.version = PW_VERSION_STREAM_EVENTS;
            e.state_changed = [](void* self, pw_stream_state, pw_stream_state s, const char* error) { static_cast<Stream*>(self)->changed(s, error); };
            e.param_changed = [](void* self, uint32_t id, const spa_pod* p) { static_cast<Stream*>(self)->format(id, p); };
            e.process = [](void* self) { static_cast<Stream*>(self)->process(); };
            return e;
        }();
        pw().stream_add_listener(stream_, &listener_, &events, this);
        uint8_t room[1024];
        spa_pod_builder b = SPA_POD_BUILDER_INIT(room, sizeof(room));
        const spa_rectangle size = SPA_RECTANGLE(1280, 720), least = SPA_RECTANGLE(1, 1), most = SPA_RECTANGLE(16384, 16384);
        const spa_fraction rate = SPA_FRACTION(60, 1), none = SPA_FRACTION(0, 1), fast = SPA_FRACTION(1000, 1);
        const auto* pod = static_cast<const spa_pod*>(spa_pod_builder_add_object(&b, SPA_TYPE_OBJECT_Format, SPA_PARAM_EnumFormat,
            SPA_FORMAT_mediaType, SPA_POD_Id(SPA_MEDIA_TYPE_video), SPA_FORMAT_mediaSubtype, SPA_POD_Id(SPA_MEDIA_SUBTYPE_raw),
            SPA_FORMAT_VIDEO_format, SPA_POD_CHOICE_ENUM_Id(5, SPA_VIDEO_FORMAT_BGRx, SPA_VIDEO_FORMAT_BGRx, SPA_VIDEO_FORMAT_BGRA, SPA_VIDEO_FORMAT_RGBx, SPA_VIDEO_FORMAT_RGBA),
            SPA_FORMAT_VIDEO_size, SPA_POD_CHOICE_RANGE_Rectangle(&size, &least, &most),
            SPA_FORMAT_VIDEO_framerate, SPA_POD_CHOICE_RANGE_Fraction(&none, &none, &fast),
            SPA_FORMAT_VIDEO_maxFramerate, SPA_POD_CHOICE_RANGE_Fraction(&rate, &none, &fast)));
        if (pw().stream_connect(stream_, PW_DIRECTION_INPUT, node, (pw_stream_flags)(PW_STREAM_FLAG_AUTOCONNECT | PW_STREAM_FLAG_MAP_BUFFERS), &pod, 1) < 0) return "the PipeWire stream can't be opened";
        return pw().thread_loop_start(loop_) < 0 ? "PipeWire's thread does not start" : "";
    }

private:
    void changed(pw_stream_state s, const char* error) {
        if (s == PW_STREAM_STATE_STREAMING) ran_ = true;
        if (s == PW_STREAM_STATE_ERROR) {
            const std::string why = std::string("PipeWire: ") + (error ? error : "error");
            if (ran_) feed_->ended(why);
            else feed_->failed(Error::Failed, why);
        } else if (s == PW_STREAM_STATE_UNCONNECTED && ran_)
            feed_->ended("the desktop ended the capture");
    }
    void format(uint32_t id, const spa_pod* p) {
        if (!p || id != SPA_PARAM_Format || spa_format_video_raw_parse(p, &info_) < 0) return;
        uint8_t room[1024];
        spa_pod_builder b = SPA_POD_BUILDER_INIT(room, sizeof(room));
        const int stride = (int)info_.size.width * 4, size = stride * (int)info_.size.height;
        const spa_pod* out[2];
        out[0] = static_cast<const spa_pod*>(spa_pod_builder_add_object(&b, SPA_TYPE_OBJECT_ParamBuffers, SPA_PARAM_Buffers,
            SPA_PARAM_BUFFERS_buffers, SPA_POD_CHOICE_RANGE_Int(4, 2, 8), SPA_PARAM_BUFFERS_blocks, SPA_POD_Int(1),
            SPA_PARAM_BUFFERS_size, SPA_POD_CHOICE_RANGE_Int(size, size, INT32_MAX), SPA_PARAM_BUFFERS_stride, SPA_POD_CHOICE_RANGE_Int(stride, stride, INT32_MAX),
            SPA_PARAM_BUFFERS_dataType, SPA_POD_CHOICE_FLAGS_Int((1 << SPA_DATA_MemPtr) | (1 << SPA_DATA_MemFd))));
        out[1] = static_cast<const spa_pod*>(spa_pod_builder_add_object(&b, SPA_TYPE_OBJECT_ParamMeta, SPA_PARAM_Meta,
            SPA_PARAM_META_type, SPA_POD_Id(SPA_META_VideoCrop), SPA_PARAM_META_size, SPA_POD_Int((int)sizeof(spa_meta_region))));
        pw().stream_update_params(stream_, out, 2);
    }
    void process() {
        const double t = now_ms();
        pw_buffer* newest = nullptr;
        while (pw_buffer* b = pw().stream_dequeue_buffer(stream_)) {
            if (newest) pw().stream_queue_buffer(stream_, newest);
            newest = b;
        }
        if (!newest) return;
        const bool got = copy(newest->buffer);
        pw().stream_queue_buffer(stream_, newest);
        if (got) feed_->spent(now_ms() - t);
    }
    bool copy(const spa_buffer* b) {
        const spa_data& d = b->datas[0];
        const int w = (int)info_.size.width, h = (int)info_.size.height;
        if (!d.data || !d.chunk || d.chunk->size == 0 || (d.chunk->flags & SPA_CHUNK_FLAG_CORRUPTED) || w < 1 || h < 1) return false;
        const int stride = d.chunk->stride > 0 ? d.chunk->stride : w * 4;
        Rect part{0, 0, w, h};
        // a window's picture lies in a larger one
        const auto* crop = static_cast<const spa_meta_region*>(spa_buffer_find_meta_data(b, SPA_META_VideoCrop, sizeof(spa_meta_region)));
        if (crop && crop->region.size.width && crop->region.size.height)
            part = cut(part, {crop->region.position.x, crop->region.position.y, (int)crop->region.size.width, (int)crop->region.size.height});
        if (part.empty() || (uint64_t)d.chunk->offset + (uint64_t)stride * (part.y + part.h - 1) + (uint64_t)(part.x + part.w) * 4 > d.maxsize) return false;
        Picture& p = box_->write();
        p.w = part.w;
        p.h = part.h;
        p.area = {0, 0, part.w, part.h};
        p.pitch = part.w * 4;
        p.rgba = info_.format == SPA_VIDEO_FORMAT_RGBx || info_.format == SPA_VIDEO_FORMAT_RGBA;
        p.room((size_t)p.pitch * p.h);
        const auto* from = static_cast<const uint8_t*>(d.data) + d.chunk->offset + (size_t)part.y * stride + (size_t)part.x * 4;
        for (int y = 0; y < p.h; y++) std::memcpy(p.data + (size_t)y * p.pitch, from + (size_t)y * stride, (size_t)p.pitch);
        box_->publish();
        feed_->picture(p.w, p.h);
        return true;
    }

    FeedPtr feed_;
    std::shared_ptr<Mailbox> box_;
    pw_thread_loop* loop_ = nullptr;
    pw_context* context_ = nullptr;
    pw_core* core_ = nullptr;
    pw_stream* stream_ = nullptr;
    spa_hook listener_{};
    spa_video_info_raw info_{};
    bool ran_ = false;
};

// ------------------------------------------------------------------------------------------------ one picked capture

class Picked {
public:
    Picked(int kinds, const Options& o, FeedPtr feed, std::shared_ptr<Mailbox> box) : kinds_(kinds), pointer_(o.pointer), feed_(std::move(feed)), box_(std::move(box)), parent_(portal_parent()) {
        g_open = true;
        thread_ = std::thread([this] {
            talk();
            g_open = false;
        });
    }
    ~Picked() {
        stop_ = true;
        thread_.join();
    }

private:
    enum Answer { Yes, No, Broken, Stopped };

    // Calls a method whose real answer is the signal Response of a request object. `fill` writes the arguments, `read` gets the results
    template <class Fill, class Read>
    Answer request(const char* method, Fill&& fill, Read&& read) {
        const std::string token = "gmscreencapture" + std::to_string(++count_);
        std::string me = dbus().bus_get_unique_name(conn_.c);
        me.erase(0, 1);
        std::replace(me.begin(), me.end(), '.', '_');
        std::string path = "/org/freedesktop/portal/desktop/request/" + me + "/" + token;
        DBusMessage* m = dbus().message_new_method_call(Bus, Object, Cast, method);
        DBusMessageIter i;
        dbus().message_iter_init_append(m, &i);
        fill(&i, token);
        const Message r = conn_.ask(m, why_);
        if (!r) return Broken;
        DBusMessageIter a;
        const char* told = nullptr;  // older portals choose another path
        if (dbus().message_iter_init(r.get(), &a) && dbus().message_iter_get_arg_type(&a) == DBUS_TYPE_OBJECT_PATH) dbus().message_iter_get_basic(&a, &told);
        if (told) path = told;
        while (!stop_) {
            const Message s(next());
            if (!s) {
                if (!dbus().connection_get_is_connected(conn_.c)) return why_ = "the D-Bus session ended", Broken;
                continue;
            }
            const char* from = dbus().message_get_path(s.get());
            if (!from || path != from || !dbus().message_is_signal(s.get(), "org.freedesktop.portal.Request", "Response")) continue;
            uint32_t code = 2;
            dbus().message_iter_init(s.get(), &a);
            dbus().message_iter_get_basic(&a, &code);
            if (code == 1) return No;
            if (code != 0) return why_ = std::string("the desktop's portal refused ") + method, Broken;
            dbus().message_iter_next(&a);
            each(&a, read);
            return Yes;
        }
        tell(path, "org.freedesktop.portal.Request");
        return Stopped;
    }
    // The next message; nullptr after a short wait
    DBusMessage* next() {
        if (DBusMessage* m = dbus().connection_pop_message(conn_.c)) return m;
        dbus().connection_read_write(conn_.c, 100);
        return dbus().connection_pop_message(conn_.c);
    }
    void tell(const std::string& path, const char* what) {  // Close
        DBusMessage* m = dbus().message_new_method_call(Bus, path.c_str(), what, "Close");
        dbus().connection_send(conn_.c, m, nullptr);
        dbus().connection_flush(conn_.c);
        dbus().message_unref(m);
    }

    void talk() {
        if (!conn_.open()) return feed_->failed(Error::Failed, "there is no D-Bus session");
        DBusError e;
        dbus().error_init(&e);
        dbus().bus_add_match(conn_.c, "type='signal',interface='org.freedesktop.portal.Request'", &e);
        dbus().bus_add_match(conn_.c, "type='signal',interface='org.freedesktop.portal.Session'", &e);
        dbus().error_free(&e);
        std::string session;
        uint32_t node = 0, kind = 0;
        Answer a = request("CreateSession", [](DBusMessageIter* i, const std::string& token) {
            Options2 o(i);
            o.add("handle_token", token);
            o.add("session_handle_token", token);
        }, [&](const std::string& key, DBusMessageIter* v) {
            const char* s = "";
            if (key == "session_handle") {
                dbus().message_iter_get_basic(v, &s);
                session = s;
            }
        });
        const char* path = session.c_str();
        if (a == Yes) a = request("SelectSources", [&](DBusMessageIter* i, const std::string& token) {
            dbus().message_iter_append_basic(i, DBUS_TYPE_OBJECT_PATH, &path);
            Options2 o(i);
            o.add("handle_token", token);
            uint32_t want = kinds_ & 3 ? (uint32_t)kinds_ & 3 : 3u;  // the portal's numbers are the same: 1 monitor, 2 window
            if (portal().sources & want) want &= portal().sources;
            o.add("types", want);
            o.add("multiple", false);
            const uint32_t cursor = pointer_ ? 2 : 1;
            if (portal().cursors & cursor) o.add("cursor_mode", cursor);
        }, [](const std::string&, DBusMessageIter*) {});
        if (a == Yes) a = request("Start", [&](DBusMessageIter* i, const std::string& token) {
            dbus().message_iter_append_basic(i, DBUS_TYPE_OBJECT_PATH, &path);
            const char* p = parent_.c_str();
            dbus().message_iter_append_basic(i, DBUS_TYPE_STRING, &p);
            Options2 o(i);
            o.add("handle_token", token);
        }, [&](const std::string& key, DBusMessageIter* v) {
            if (key != "streams") return;
            DBusMessageIter list, one;
            dbus().message_iter_recurse(v, &list);
            if (dbus().message_iter_get_arg_type(&list) != DBUS_TYPE_STRUCT) return;
            dbus().message_iter_recurse(&list, &one);
            dbus().message_iter_get_basic(&one, &node);
            if (dbus().message_iter_next(&one)) each(&one, [&](const std::string& k, DBusMessageIter* x) { if (k == "source_type") dbus().message_iter_get_basic(x, &kind); });
        });
        g_open = false;
        if (a == Yes && !node) a = Broken, why_ = "the desktop's portal gave no stream";
        if (a == Yes) {
            feed_->name("", kind == 1 ? Kind::Monitor : kind == 2 ? Kind::Window : Kind::Unknown);
            const int fd = remote(path);
            Stream stream(feed_, box_);
            why_ = fd < 0 ? "the desktop's portal gave no PipeWire connection" : stream.open(fd, node);
            if (!why_.empty()) feed_->failed(Error::Failed, why_);
            else watch(session);
        } else if (a == No)
            feed_->failed(Error::Cancelled, "");
        else if (a == Broken)
            feed_->failed(Error::Failed, why_);
        if (!session.empty()) tell(session, "org.freedesktop.portal.Session");
    }
    int remote(const char* path) {
        DBusMessage* m = dbus().message_new_method_call(Bus, Object, Cast, "OpenPipeWireRemote");
        DBusMessageIter i;
        dbus().message_iter_init_append(m, &i);
        dbus().message_iter_append_basic(&i, DBUS_TYPE_OBJECT_PATH, &path);
        { Options2 o(&i); }
        const Message r = conn_.ask(m, why_);
        int fd = -1;
        DBusMessageIter a;
        if (r && dbus().message_iter_init(r.get(), &a) && dbus().message_iter_get_arg_type(&a) == DBUS_TYPE_UNIX_FD) dbus().message_iter_get_basic(&a, &fd);
        return fd;
    }
    // While the pictures come: the player can end it from the desktop, and the window can be closed
    void watch(const std::string& session) {
        while (!stop_ && !feed_->over()) {
            const Message s(next());
            const char* from = s ? dbus().message_get_path(s.get()) : nullptr;
            if (from && session == from && dbus().message_is_signal(s.get(), "org.freedesktop.portal.Session", "Closed")) feed_->ended("the desktop ended the capture");
            if (!s && !dbus().connection_get_is_connected(conn_.c)) feed_->ended("the D-Bus session ended");
        }
        // the last picture stays, and the desktop's sign goes away at once
    }

    const int kinds_;
    const bool pointer_;
    FeedPtr feed_;
    std::shared_ptr<Mailbox> box_;
    const std::string parent_;
    Connection conn_;
    std::string why_;
    int count_ = 0;
    std::atomic<bool> stop_{false};
    std::thread thread_;
};

class PortalSource : public MemorySource {
public:
    PortalSource(int kinds, const Options& o, const FeedPtr& feed) : MemorySource(std::make_shared<Mailbox>()), p_(std::make_unique<Picked>(kinds, o, feed, box_)) {}

private:
    std::unique_ptr<Picked> p_;
};

}  // namespace

bool portal_works() {
    if (portal().works) return true;
    fail(Error::NotSupported, portal().why);
    return false;
}
bool portal_pointer_choice() { return (portal().cursors & 3) == 3; }
bool portal_open() { return g_open; }
int portal_start(int kinds, const Options& o, const FeedPtr& feed, SourcePtr& out) {
    if (kinds != 0 && !(kinds & 3)) return fail(Error::InvalidArgument, "only a browser has tabs");
    out = std::make_unique<PortalSource>(kinds, o, feed);
    return 0;
}

}  // namespace gsc::lin
