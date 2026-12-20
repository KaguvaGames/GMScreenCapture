// macOS: ScreenCaptureKit (12.3 and newer). The pictures come as IOSurfaces, which OpenGL reads without a copy. The system's own sign in
// the menu bar and its questions stay as they are. Nothing here asks for the permission except screen_capture_request_permission.
#define GL_SILENCE_DEPRECATION
#include "gsc_core.h"
#include "graphics/gsc_gl.h"

#import <AppKit/AppKit.h>
#import <OpenGL/CGLCurrent.h>
#import <OpenGL/CGLIOSurface.h>
#import <ScreenCaptureKit/ScreenCaptureKit.h>
#include <sys/sysctl.h>

#include <cmath>

using gsc::Error;
using gsc::Kind;

namespace {

bool apple_silicon() {
    static const bool yes = [] {
        int v = 0;
        size_t n = sizeof v;
        return sysctlbyname("hw.optional.arm64", &v, &n, nullptr, 0) == 0 && v != 0;
    }();
    return yes;
}
std::string text(NSString* s) { return s ? std::string(s.UTF8String ?: "") : ""; }

// What the window server tells about one window, also without the permission. nil: it is closed
NSDictionary* facts(CGWindowID id) {
    const void* ids[1] = {(const void*)(uintptr_t)id};
    CFArrayRef one = CFArrayCreate(nullptr, ids, 1, nullptr);
    NSArray* a = CFBridgingRelease(CGWindowListCreateDescriptionFromArray(one));
    CFRelease(one);
    return a.firstObject;
}
NSWindow* own_window(CGWindowID id) {
    for (NSWindow* w in NSApp.windows)
        if ((CGWindowID)w.windowNumber == id) return w;
    return nil;
}

std::atomic<bool> g_picking{false};

}  // namespace

// ------------------------------------------------------------------------------------------------ one capture

API_AVAILABLE(macos(12.3))
@interface GSCGrabber : NSObject <SCStreamOutput, SCStreamDelegate>
@end
@implementation GSCGrabber {
  @public
    gsc::FeedPtr feed;
    gsc::Options options;
    std::mutex m;
    SCStream* stream;
    SCStreamConfiguration* config;
    dispatch_queue_t queue;
    dispatch_source_t watch;
    CMSampleBufferRef newest;
    gsc::Rect inside;  // the picture's place in the surface
    uint64_t number;
    size_t asked_w, asked_h;
    CGWindowID window;
    bool closed;
}

- (void)configure:(SCStreamConfiguration*)c {
    c.showsCursor = options.pointer;
    c.queueDepth = 5;
    c.minimumFrameInterval = options.max_fps > 0 ? CMTimeMakeWithSeconds(0.7 / options.max_fps, 100000) : kCMTimeZero;
    c.pixelFormat = kCVPixelFormatType_32BGRA;
    c.colorSpaceName = kCGColorSpaceSRGB;
    if (options.hdr) {
        if (@available(macOS 15.0, *)) {
            c.captureDynamicRange = SCCaptureDynamicRangeHDRLocalDisplay;
            c.pixelFormat = kCVPixelFormatType_64RGBAHalf;
            c.colorSpaceName = kCGColorSpaceExtendedLinearSRGB;
        }
    }
    if (@available(macOS 14.0, *)) {
        c.ignoreShadowsSingleWindow = YES;
        c.captureResolution = SCCaptureResolutionBest;
    }
}

- (void)begin:(SCContentFilter*)filter width:(double)w height:(double)h {
    std::lock_guard<std::mutex> l(m);
    if (closed) return;
    if (@available(macOS 14.0, *)) {
        w = filter.contentRect.size.width * filter.pointPixelScale;
        h = filter.contentRect.size.height * filter.pointPixelScale;
    }
    config = [SCStreamConfiguration new];
    [self configure:config];
    config.width = asked_w = (size_t)std::max(1.0, std::round(w));
    config.height = asked_h = (size_t)std::max(1.0, std::round(h));
    queue = dispatch_queue_create("gmscreencapture", DISPATCH_QUEUE_SERIAL);
    if (![self open:filter] || !window) return;
    // minimised, hidden, closed: ScreenCaptureKit only stops sending pictures then
    watch = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER, 0, 0, queue);
    dispatch_source_set_timer(watch, DISPATCH_TIME_NOW, NSEC_PER_SEC / 5, NSEC_PER_SEC / 20);
    const CGWindowID which = window;
    const gsc::FeedPtr f = feed;
    dispatch_source_set_event_handler(watch, ^{
        NSDictionary* d = facts(which);
        if (!d) f->ended("the window was closed");
        else f->minimised(![d[(id)kCGWindowIsOnscreen] boolValue]);
    });
    dispatch_resume(watch);
}

// Opens the stream; m is held
- (bool)open:(SCContentFilter*)filter {
    stream = [[SCStream alloc] initWithFilter:filter configuration:config delegate:self];
    NSError* e = nil;
    if (![stream addStreamOutput:self type:SCStreamOutputTypeScreen sampleHandlerQueue:queue error:&e]) {
        feed->failed(Error::Failed, text(e.localizedDescription));
        return false;
    }
    const gsc::FeedPtr f = feed;
    [stream startCaptureWithCompletionHandler:^(NSError* error) {
        if (error) f->failed(error.code == SCStreamErrorUserDeclined ? Error::PermissionNeeded : Error::Failed, text(error.localizedDescription));
    }];
    return true;
}


- (void)stream:(SCStream*)s didOutputSampleBuffer:(CMSampleBufferRef)sample ofType:(SCStreamOutputType)type {
    if (type != SCStreamOutputTypeScreen || !CMSampleBufferIsValid(sample)) return;
    const double t = gsc::now_ms();
    NSArray* all = (__bridge NSArray*)CMSampleBufferGetSampleAttachmentsArray(sample, false);
    NSDictionary* d = all.firstObject;
    CVImageBufferRef image = CMSampleBufferGetImageBuffer(sample);
    if (!image || !CVPixelBufferGetIOSurface(image) || [d[SCStreamFrameInfoStatus] integerValue] != SCFrameStatusComplete) return;
    const int sw = (int)CVPixelBufferGetWidth(image), sh = (int)CVPixelBufferGetHeight(image);
    CGRect r = CGRectMake(0, 0, sw, sh);
    CGRectMakeWithDictionaryRepresentation((__bridge CFDictionaryRef)d[SCStreamFrameInfoContentRect], &r);
    const double factor = d[SCStreamFrameInfoScaleFactor] ? [d[SCStreamFrameInfoScaleFactor] doubleValue] : 1, shrunk = d[SCStreamFrameInfoContentScale] ? [d[SCStreamFrameInfoContentScale] doubleValue] : 1;
    const gsc::Rect part = gsc::cut({0, 0, sw, sh}, {(int)std::lround(r.origin.x * factor), (int)std::lround(r.origin.y * factor), (int)std::lround(r.size.width * factor), (int)std::lround(r.size.height * factor)});
    if (part.empty()) return;
    {
        std::lock_guard<std::mutex> l(m);
        if (closed) return;
        // the real size, when the surface is too small or too large for it
        const size_t w = shrunk > 0 && shrunk < 0.999 ? (size_t)std::lround(part.w / shrunk) : (size_t)part.w, h = shrunk > 0 && shrunk < 0.999 ? (size_t)std::lround(part.h / shrunk) : (size_t)part.h;
        if (w != asked_w || h != asked_h) {
            config.width = asked_w = w;
            config.height = asked_h = h;
            [stream updateConfiguration:config completionHandler:nil];
        }
        if (shrunk < 0.999) return;  // the next one comes in its real size
        if (newest) CFRelease(newest);
        newest = (CMSampleBufferRef)CFRetain(sample);
        inside = part;
        number++;
    }
    feed->spent(gsc::now_ms() - t);
    feed->picture(part.w, part.h);
}

- (void)stream:(SCStream*)s didStopWithError:(NSError*)error {
    if (error.code == SCStreamErrorUserDeclined) feed->failed(Error::PermissionNeeded, "");
    else feed->ended(error.code == SCStreamErrorUserStopped ? "the player ended it" : text(error.localizedDescription));
}

- (void)change {
    std::lock_guard<std::mutex> l(m);
    if (closed || !stream) return;
    [self configure:config];
    [stream updateConfiguration:config completionHandler:nil];
}
- (void)close {
    std::lock_guard<std::mutex> l(m);
    closed = true;
    if (watch) dispatch_source_cancel(watch);
    watch = nil;
    if (stream) [stream stopCaptureWithCompletionHandler:^(NSError*) {}];
    stream = nil;
    if (newest) CFRelease(newest);
    newest = nullptr;
}
@end

// ------------------------------------------------------------------------------------------------ the system's picker

API_AVAILABLE(macos(14.0))
@interface GSCPicker : NSObject <SCContentSharingPickerObserver>
@property(strong) GSCGrabber* grabber;
@end
@implementation GSCPicker
- (void)present:(int)kinds {
    g_picking = true;
    SCContentSharingPicker* p = SCContentSharingPicker.sharedPicker;
    SCContentSharingPickerConfiguration* c = [SCContentSharingPickerConfiguration new];
    SCContentSharingPickerMode modes = 0;
    if (kinds == 0 || (kinds & (int)Kind::Monitor)) modes |= SCContentSharingPickerModeSingleDisplay;
    if (kinds == 0 || (kinds & (int)Kind::Window)) modes |= SCContentSharingPickerModeSingleWindow;
    c.allowedPickerModes = modes;
    p.defaultConfiguration = c;
    [p addObserver:self];
    p.active = YES;
    if (kinds == (int)Kind::Monitor) [p presentPickerUsingContentStyle:SCShareableContentStyleDisplay];
    else if (kinds == (int)Kind::Window) [p presentPickerUsingContentStyle:SCShareableContentStyleWindow];
    else [p present];
}
- (void)done {
    [SCContentSharingPicker.sharedPicker removeObserver:self];
    SCContentSharingPicker.sharedPicker.active = NO;
    g_picking = false;
}
- (void)contentSharingPicker:(SCContentSharingPicker*)p didUpdateWithFilter:(SCContentFilter*)filter forStream:(SCStream*)s {
    [self done];
    self.grabber->feed->name("", filter.style == SCShareableContentStyleDisplay ? Kind::Monitor : filter.style == SCShareableContentStyleWindow ? Kind::Window : Kind::Unknown);
    [self.grabber begin:filter width:0 height:0];
}
- (void)contentSharingPicker:(SCContentSharingPicker*)p didCancelForStream:(SCStream*)s {
    [self done];
    self.grabber->feed->failed(Error::Cancelled, "");
}
- (void)contentSharingPickerStartDidFailWithError:(NSError*)error {
    [self done];
    self.grabber->feed->failed(Error::Failed, text(error.localizedDescription));
}
@end

namespace {

class API_AVAILABLE(macos(12.3)) Kit : public gsc::Source {
public:
    explicit Kit(GSCGrabber* g) : g_(g) {}
    ~Kit() override {
        if (@available(macOS 14.0, *)) [(GSCPicker*)picker_ done];
        [g_ close];
        if (tex_) glDeleteTextures(1, &tex_);
    }
    void pick(int kinds) API_AVAILABLE(macos(14.0)) {
        GSCPicker* p = [GSCPicker new];
        p.grabber = g_;
        picker_ = p;
        [p present:kinds];
    }
    uint64_t take(int& w, int& h) override {
        std::lock_guard<std::mutex> l(g_->m);
        if (!g_->newest) return 0;
        w = g_->inside.w;
        h = g_->inside.h;
        return g_->number;
    }
    int draw(const gsc::Rect& part) override {
        CMSampleBufferRef sample = nullptr;
        gsc::Rect in;
        {
            std::lock_guard<std::mutex> l(g_->m);
            if (!g_->newest) return gsc::fail(Error::NoPicture);
            sample = (CMSampleBufferRef)CFRetain(g_->newest);
            in = g_->inside;
        }
        const int r = show(CVPixelBufferGetIOSurface(CMSampleBufferGetImageBuffer(sample)), in, part);
        CFRelease(sample);
        return r;
    }
    bool gpu() const override { return true; }
    bool hdr() const override { return g_->options.hdr; }
    void set_max_fps(double f) override {
        g_->options.max_fps = f;
        [g_ change];
    }
    int set_pointer(bool on) override {
        g_->options.pointer = on;
        [g_ change];
        return 0;
    }

private:
    int show(IOSurfaceRef s, const gsc::Rect& in, const gsc::Rect& want) {
        const gsc::Rect part = gsc::cut({in.x + want.x, in.y + want.y, want.w, want.h}, in);
        CGLContextObj ctx = CGLGetCurrentContext();
        if (!ctx) return gsc::fail(Error::NoGraphics);
        if (part.empty()) return gsc::fail(Error::NoPicture);
        constexpr GLenum Rectangle = 0x84F5, Binding = 0x84F6;
        GLint was = 0;
        glGetIntegerv(Binding, &was);
        if (!tex_) glGenTextures(1, &tex_);
        glBindTexture(Rectangle, tex_);
        gsc::gl::Tex t;
        t.id = tex_;
        t.target = Rectangle;
        t.w = (int)IOSurfaceGetWidth(s);
        t.h = (int)IOSurfaceGetHeight(s);
        const bool half = IOSurfaceGetPixelFormat(s) == kCVPixelFormatType_64RGBAHalf;
        const CGLError e = half ? CGLTexImageIOSurface2D(ctx, Rectangle, 0x881A /* RGBA16F */, t.w, t.h, GL_RGBA, 0x140B /* half float */, s, 0)
                                : CGLTexImageIOSurface2D(ctx, Rectangle, GL_RGBA, t.w, t.h, GL_BGRA, GL_UNSIGNED_INT_8_8_8_8_REV, s, 0);
        glBindTexture(Rectangle, (GLuint)was);
        if (e != kCGLNoError) return gsc::fail(Error::Failed, std::string("CGLTexImageIOSurface2D: ") + CGLErrorString(e));
        return gsc::gl::blit(t, part);
    }
    GSCGrabber* g_;
    id picker_ = nil;
    GLuint tex_ = 0;
};

}  // namespace

// ------------------------------------------------------------------------------------------------ what there is

namespace gsc::plat {

const char* name() { return "macos"; }
Backend backend() {
    if (@available(macOS 12.3, *)) return Backend::ScreenCaptureKit;
    fail(Error::NotSupported, "macOS 12.3 or newer is needed");
    return Backend::None;
}
bool supports(Feature f) {
    if (backend() == Backend::None) return false;
    if (f == Feature::Picker) {
        if (@available(macOS 14.0, *)) return true;
        fail(Error::NotSupported, "the system's picker needs macOS 14 or newer");
        return false;
    }
    if (f == Feature::Hdr) {
        if (@available(macOS 15.0, *))
            if (apple_silicon()) return true;
        fail(Error::NotSupported, "bright colours need macOS 15 or newer and Apple silicon");
        return false;
    }
    return true;
}
Permission permission() {
    if (backend() == Backend::None) return Permission::NotSupported;
    return CGPreflightScreenCaptureAccess() ? Permission::Granted : Permission::Missing;
}
Permission request_permission() {
    if (backend() == Backend::None) return Permission::NotSupported;
    return CGRequestScreenCaptureAccess() ? Permission::Granted : Permission::Missing;
}

int monitors(std::vector<Monitor>& out) {
    for (NSScreen* s in NSScreen.screens) {
        const auto id = (CGDirectDisplayID)[s.deviceDescription[@"NSScreenNumber"] unsignedIntValue];
        const CGRect r = CGDisplayBounds(id);
        Monitor m{};
        m.id = id;
        m.name = text(s.localizedName);
        m.x = (int)std::lround(r.origin.x);
        m.y = (int)std::lround(r.origin.y);
        m.width = (int)std::lround(r.size.width);
        m.height = (int)std::lround(r.size.height);
        m.scale = s.backingScaleFactor;
        if (CGDisplayModeRef mode = CGDisplayCopyDisplayMode(id)) {
            m.refresh_rate = CGDisplayModeGetRefreshRate(mode);
            CGDisplayModeRelease(mode);
        }
        if (@available(macOS 12.0, *))
            if (m.refresh_rate == 0) m.refresh_rate = (double)s.maximumFramesPerSecond;
        m.is_primary = id == CGMainDisplayID();
        m.is_hdr = s.maximumExtendedDynamicRangeColorComponentValue > 1.0;
        out.push_back(std::move(m));
    }
    return 0;
}

int windows(bool with_own, std::vector<Window>& out) {
    NSArray* all = CFBridgingRelease(CGWindowListCopyWindowInfo(kCGWindowListOptionAll | kCGWindowListExcludeDesktopElements, kCGNullWindowID));
    const int me = getpid();
    for (NSDictionary* d in all) {
        if ([d[(id)kCGWindowLayer] intValue] != 0 || [d[(id)kCGWindowAlpha] doubleValue] <= 0) continue;
        Window w{};
        w.id = [d[(id)kCGWindowNumber] doubleValue];
        w.is_own = [d[(id)kCGWindowOwnerPID] intValue] == me;
        if (w.is_own && !with_own) continue;
        const bool on = [d[(id)kCGWindowIsOnscreen] boolValue];
        w.title = text(d[(id)kCGWindowName]);
        if (w.is_own) {
            NSWindow* n = own_window((CGWindowID)w.id);
            if (!on && !n.miniaturized) continue;
            w.title = text(n.title);
        } else if (!on && w.title.empty())
            continue;  // programs keep many hidden windows without a name
        w.is_minimised = !on;
        w.app = text(d[(id)kCGWindowOwnerName]);
        CGRect r = CGRectZero;
        CGRectMakeWithDictionaryRepresentation((__bridge CFDictionaryRef)d[(id)kCGWindowBounds], &r);
        w.x = (int)std::lround(r.origin.x);
        w.y = (int)std::lround(r.origin.y);
        w.width = (int)std::lround(r.size.width);
        w.height = (int)std::lround(r.size.height);
        if (w.width < 2 || w.height < 2) continue;
        out.push_back(std::move(w));
    }
    return 0;
}

// ------------------------------------------------------------------------------------------------ starting

static GSCGrabber* grabber(const Options& o, const FeedPtr& feed) API_AVAILABLE(macos(12.3)) {
    GSCGrabber* g = [GSCGrabber new];
    g->feed = feed;
    g->options = o;
    return g;
}

int start_monitor(double id, const Options& o, const FeedPtr& feed, SourcePtr& out) {
    if (@available(macOS 12.3, *)) {
        if (!CGPreflightScreenCaptureAccess()) return fail(Error::PermissionNeeded);
        if (!(id >= 1 && id <= 4294967295.0)) return fail(Error::NotFound);
        const auto want = (CGDirectDisplayID)id;
        NSScreen* screen = nil;
        for (NSScreen* s in NSScreen.screens)
            if ([s.deviceDescription[@"NSScreenNumber"] unsignedIntValue] == want) screen = s;
        if (!screen) return fail(Error::NotFound);
        feed->name(text(screen.localizedName), Kind::Monitor);
        const CGFloat scale = screen.backingScaleFactor;
        GSCGrabber* g = grabber(o, feed);
        [SCShareableContent getShareableContentExcludingDesktopWindows:NO onScreenWindowsOnly:YES completionHandler:^(SCShareableContent* content, NSError* error) {
            for (SCDisplay* d in content.displays)
                if (d.displayID == want) return [g begin:[[SCContentFilter alloc] initWithDisplay:d excludingWindows:@[]] width:d.width * scale height:d.height * scale];
            feed->failed(error ? Error::Failed : Error::NotFound, text(error.localizedDescription));
        }];
        out = std::make_unique<Kit>(g);
        return 0;
    }
    return fail(Error::NotSupported);
}

int start_window(double id, const Options& o, const FeedPtr& feed, SourcePtr& out) {
    if (@available(macOS 12.3, *)) {
        const bool sane = id >= 1 && id <= 4294967295.0;
        const auto want = (CGWindowID)(sane ? id : 0);
        NSWindow* own = sane ? own_window(want) : nil;
        bool free_of_charge = false;  // a program may always look at its own windows
        if (own)
            if (@available(macOS 14.4, *)) free_of_charge = true;
        if (!free_of_charge && !CGPreflightScreenCaptureAccess()) return fail(Error::PermissionNeeded);
        NSDictionary* d = sane ? facts(want) : nil;
        if (!d) return fail(Error::NotFound);
        feed->name(own ? text(own.title) : text(d[(__bridge NSString*)kCGWindowName]), Kind::Window);
        GSCGrabber* g = grabber(o, feed);
        g->window = want;
        const CGFloat scale = own ? own.backingScaleFactor : NSScreen.mainScreen.backingScaleFactor;
        void (^go)(SCShareableContent*, NSError*) = ^(SCShareableContent* content, NSError* error) {
            for (SCWindow* w in content.windows)
                if (w.windowID == want) return [g begin:[[SCContentFilter alloc] initWithDesktopIndependentWindow:w] width:w.frame.size.width * scale height:w.frame.size.height * scale];
            feed->failed(error ? Error::Failed : Error::NotFound, text(error.localizedDescription));
        };
        if (free_of_charge) {
            if (@available(macOS 14.4, *)) [SCShareableContent getCurrentProcessShareableContentWithCompletionHandler:go];
        } else
            [SCShareableContent getShareableContentExcludingDesktopWindows:YES onScreenWindowsOnly:NO completionHandler:go];
        out = std::make_unique<Kit>(g);
        return 0;
    }
    return fail(Error::NotSupported);
}

int start_picker(int kinds, const Options& o, const FeedPtr& feed, SourcePtr& out) {
    if (@available(macOS 14.0, *)) {
        if (g_picking) return fail(Error::Busy);
        if (kinds != 0 && !(kinds & 3)) return fail(Error::InvalidArgument, "only a browser has tabs");
        auto kit = std::make_unique<Kit>(grabber(o, feed));
        kit->pick(kinds & 3);
        out = std::move(kit);
        return 0;
    }
    return fail(Error::NotSupported);
}

int set_graphics(double, double) { return 0; }
void shutdown() {}

}  // namespace gsc::plat
