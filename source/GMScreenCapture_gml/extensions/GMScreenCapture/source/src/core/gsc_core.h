// GMScreenCapture: what the API (native/), the engine (core/) and the platforms (platform/) share.
#pragma once

#include "native/GMScreenCaptureInternal_native.h"

#include <atomic>
#include <chrono>
#include <cstdint>
#include <functional>
#include <memory>
#include <mutex>
#include <string>
#include <vector>

namespace gsc {

using Error = gm_enums::ScreenCaptureError;
using Kind = gm_enums::ScreenCaptureKind;
using State = gm_enums::ScreenCaptureState;
using EventType = gm_enums::ScreenCaptureEventType;
using Backend = gm_enums::ScreenCaptureBackend;
using Feature = gm_enums::ScreenCaptureFeature;
using Permission = gm_enums::ScreenCapturePermission;
using Monitor = gm_structs::ScreenCaptureMonitor;
using Window = gm_structs::ScreenCaptureWindow;

// The last error. Each thread has its own, so a capture's thread can't write over the game's
void ok();
int fail(Error e, const std::string& text = "");
int last_code();
std::string last_text();

double now_ms();  // steady clock

struct Rect {
    int x = 0, y = 0, w = 0, h = 0;
    bool operator==(const Rect& o) const { return x == o.x && y == o.y && w == o.w && h == o.h; }
    bool operator!=(const Rect& o) const { return !(*this == o); }
    bool empty() const { return w <= 0 || h <= 0; }
    bool holds(const Rect& o) const { return o.x >= x && o.y >= y && (long long)o.x + o.w <= (long long)x + w && (long long)o.y + o.h <= (long long)y + h; }
};
Rect cut(const Rect& a, const Rect& b);
// The part of a picture of w x h that a region asks for: all of it when the region is empty
Rect part_of(const Rect& region, int w, int h);

struct Options {
    double max_fps = 0;
    bool pointer = true;
    bool hdr = false;
    Rect region;
};

// The way from a platform's threads to the game: state, events, counters. A capture and its platform part share one
class Feed {
public:
    Feed(int handle, std::function<void(const gm_structs::ScreenCaptureEvent&)> cb) : handle_(handle), cb_(std::move(cb)) {}
    int handle() const { return handle_; }

    void picture(int w, int h);  // a new picture of this size is ready (Started and Resized come from here)
    void spent(double ms);       // what it cost the platform's thread
    void minimised(bool on);
    void ended(const std::string& why);
    void failed(Error e, const std::string& text);
    void name(const std::string& n, Kind k);
    void close();                // no more events; waits for one that is being sent

    bool over() const;           // Ended, failed or closed
    State state() const;
    void fill(gm_structs::ScreenCaptureInfo& out) const;

private:
    void send(EventType t, Error e, const std::string& text);  // with the lock held
    mutable std::mutex m_;
    const int handle_;
    std::function<void(const gm_structs::ScreenCaptureEvent&)> cb_;
    State state_ = State::Starting;
    bool closed_ = false;
    int w_ = 0, h_ = 0;
    double pictures_ = 0, thread_ms_ = 0;
    std::string name_;
    Kind kind_ = Kind::Unknown;
};
using FeedPtr = std::shared_ptr<Feed>;

// One running capture of a platform. Made, used and destroyed on the game's thread; its destructor stops everything it started
class Source {
public:
    virtual ~Source() = default;
    // Makes the newest picture the current one. Gives its number (they only go up), 0 while there is none, and its size
    virtual uint64_t take(int& w, int& h) = 0;
    // Draws this part of the current picture over the whole surface that is the target now
    virtual int draw(const Rect& part) = 0;
    // Can the current picture show this part? (a platform may only copy the region)
    virtual bool has(const Rect&) const { return true; }
    virtual bool gpu() const { return false; }
    virtual bool hdr() const { return false; }
    virtual void set_region(const Rect&) {}
    virtual void set_max_fps(double) {}
    virtual int set_pointer(bool) { return fail(Error::NotSupported, "the mouse pointer can't be changed while this capture runs"); }
};
using SourcePtr = std::unique_ptr<Source>;

// A thread-safe hand-over of pictures in memory: the writer never waits for the reader, the reader always gets the newest
struct Picture {
    virtual ~Picture() = default;
    virtual bool room(size_t bytes) { own.resize(bytes); data = own.data(); return true; }
    uint8_t* data = nullptr;
    std::vector<uint8_t> own;
    int w = 0, h = 0;      // the whole picture
    Rect area;             // the part of it `data` holds
    int pitch = 0;         // bytes from row to row
    bool rgba = false;     // R G B A; otherwise B G R A
    uint64_t number = 0;
};
class Mailbox {
public:
    explicit Mailbox(std::function<std::unique_ptr<Picture>()> make = [] { return std::make_unique<Picture>(); });
    Picture& write() { return *write_; }
    void publish();
    const Picture* read();  // the newest one; nullptr before the first

private:
    std::mutex m_;
    std::unique_ptr<Picture> write_, ready_, read_;
    uint64_t number_ = 0;
    bool fresh_ = false;
};
// The pointer's picture over a BGRA one. `argb`: colours already multiplied by alpha
void blend_pointer(Picture& p, int x, int y, int w, int h, const uint32_t* argb, int pitch_px);

// ------------------------------------------------------------------------------------------------ the engine

std::string version();
int start(std::function<int(FeedPtr, const Options&, SourcePtr&)> open, const std::optional<gm_structs::ScreenCaptureOptions>& o,
          std::function<void(const gm_structs::ScreenCaptureEvent&)> cb);
int stop(int handle);
void shutdown();
int state(int handle);
int size(int handle, bool height);
gm_structs::ScreenCaptureInfo info(int handle);
int set_region(int handle, const Rect& r);
int set_max_fps(int handle, double fps);
int set_pointer(int handle, bool visible);
int poll(int handle, bool again);
int is_hdr(int handle);
int draw(int handle);

// ------------------------------------------------------------------------------------------------ the platforms

namespace plat {
const char* name();
Backend backend();
bool supports(Feature f);  // sets the last error when not
Permission permission();
Permission request_permission();
int monitors(std::vector<Monitor>& out);
int windows(bool with_own, std::vector<Window>& out);
int start_monitor(double id, const Options& o, const FeedPtr& feed, SourcePtr& out);
int start_window(double id, const Options& o, const FeedPtr& feed, SourcePtr& out);
int start_picker(int kinds, const Options& o, const FeedPtr& feed, SourcePtr& out);
int set_graphics(double device, double context);
void shutdown();
}  // namespace plat

}  // namespace gsc
