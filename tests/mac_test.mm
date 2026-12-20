// Tests libGMScreenCapture.dylib without GameMaker and without the screen recording permission: what it answers then, and a picture of
// this test's OWN window, which macOS always allows (14.4 and newer). It never asks for the permission.   bash tests/run_mac.sh
#define GL_SILENCE_DEPRECATION
#import <AppKit/AppKit.h>
#import <OpenGL/OpenGL.h>
#import <OpenGL/gl.h>
#import <OpenGL/glext.h>
#include <dlfcn.h>
#include <string>
#include <vector>
static int good, bad, skipped; static void* lib;
static bool ok(bool v, std::string w) { v ? good++ : bad++; if (!v) printf("FAILED %s\n", w.c_str()); return v; }
template <class F> static F* sym(const char* n) { auto f = (F*)dlsym(lib, (std::string("__EXT_NATIVE__") + n).c_str()); if (!f) { printf("missing %s\n", n); exit(2); } return f; }
static double c0(const char* n) { return sym<double()>(n)(); }
static double c1(const char* n, double a) { return sym<double(double)>(n)(a); }
static double c2(const char* n, double a, double b) { return sym<double(double, double)>(n)(a, b); }
static std::string last() { return sym<char*()>("screen_capture_last_error")(); }
static void same(double a, double b, std::string w) { ok(a == b, w + ": " + std::to_string(a) + ", not " + std::to_string(b) + " " + last()); }
static int types[16], errors[16];
static void pump() {
    static uint8_t b[65536]; int n = (int)sym<double(char*, double)>("GMScreenCapture_invocation_handler")((char*)b, sizeof b);
    for (int p = 3; p < n;) { p += 8; if (b[p++] != 1) continue; p += 8; int v[3], len; memcpy(v, b + p, 12); memcpy(&len, b + p + 12, 4); printf("  event %d, error %d, %s\n", v[0], v[2], (char*)b + p + 16); types[v[0]]++; errors[v[0]] = v[2]; p += 16 + len + 1 + 8; }
}
static void wait(double s, bool (^until)() = nil) { NSDate* e = [NSDate dateWithTimeIntervalSinceNow:s]; while (e.timeIntervalSinceNow > 0 && !(until && until())) { @autoreleasepool { NSEvent* ev; while ((ev = [NSApp nextEventMatchingMask:NSEventMaskAny untilDate:[NSDate dateWithTimeIntervalSinceNow:0.005] inMode:NSDefaultRunLoopMode dequeue:YES])) [NSApp sendEvent:ev]; pump(); } } }
static int start(const char* fn, double id, bool pointer = false) { uint8_t b[64]; int p = 0; memcpy(b, &id, 8); p = 8; b[p++] = 1; b[p++] = 0; b[p++] = 1; b[p++] = pointer; for (int i = 0; i < 5; i++) b[p++] = 0; uint64_t h = 7; memcpy(b + p, &h, 8); p += 8; return (int)sym<double(char*, double)>(fn)((char*)b, p); }
static const uint32_t swatch[] = {0xc86432, 0x0a141e, 0xfaf0e6, 0x8000ff, 0x008080, 0xff8000, 0x404040, 0x010203};
@interface GSCPattern : NSView
@property int count;
@end
@implementation GSCPattern
- (BOOL)isFlipped { return YES; }
- (void)drawRect:(NSRect)r {
    const int w = self.bounds.size.width, h = self.bounds.size.height;
    auto box = [](int x, int y, int bw, int bh, uint32_t c) { [[NSColor colorWithSRGBRed:(c >> 16) / 255.0 green:(c >> 8 & 255) / 255.0 blue:(c & 255) / 255.0 alpha:1] setFill]; NSRectFill(NSMakeRect(x, y, bw, bh)); };
    box(0, 0, w, h, 0x808080); box(0, 0, 40, 40, 0xff0000); box(w - 40, 0, 40, 40, 0x00ff00); box(0, h - 40, 40, 40, 0x0000ff); box(w - 40, h - 40, 40, 40, 0xffff00);
    for (int i = 0; i < 16; i++) box(60 + i * 16, 60, 16, 20, i * 17 * 0x010101);
    for (int i = 0; i < 8; i++) box(60 + i * 16, 90, 16, 20, swatch[i]);
    for (int i = 0; i < 16; i++) box(60 + i * 12, 150, 12, 16, _count >> i & 1 ? 0xffffff : 0);
}
@end
static std::vector<uint8_t> look(int cap, int& w, int& h) {
    wait(3, ^bool { return c2("__screen_capture_poll", cap, 1) == 1; });
    w = (int)c1("screen_capture_get_width", cap); h = (int)c1("screen_capture_get_height", cap);
    if (!ok(w > 0 && h > 0, "a picture " + last())) return {};
    GLuint t, f; glGenTextures(1, &t); glBindTexture(GL_TEXTURE_2D, t); glTexImage2D(GL_TEXTURE_2D, 0, GL_RGBA8, w, h, 0, GL_RGBA, GL_UNSIGNED_BYTE, nullptr); glBindTexture(GL_TEXTURE_2D, 0);
    glGenFramebuffersEXT(1, &f); glBindFramebufferEXT(GL_FRAMEBUFFER_EXT, f); glFramebufferTexture2DEXT(GL_FRAMEBUFFER_EXT, GL_COLOR_ATTACHMENT0_EXT, GL_TEXTURE_2D, t, 0);
    same(c2("__screen_capture_draw_target", cap, 0), 0, "draw");
    std::vector<uint8_t> px((size_t)w * h * 4); glPixelStorei(GL_PACK_ALIGNMENT, 1); glReadPixels(0, 0, w, h, GL_RGBA, GL_UNSIGNED_BYTE, px.data()); same(glGetError(), 0, "OpenGL error");
    glBindFramebufferEXT(GL_FRAMEBUFFER_EXT, 0); glDeleteFramebuffersEXT(1, &f); glDeleteTextures(1, &t); return px;
}
// up to 8 off: on an unlocked screen macOS turns the colours through the screen's profile and back (blue came as 6 0 255)
static void check(int cap, int cw, int ch, double scale, const char* what) {
    int w, h; auto px = look(cap, w, h); if (px.empty()) return;
    const int top = h - (int)(ch * scale); int wrong = 0, worst = 0; std::string first;
    auto at = [&](double x, double y, uint32_t c) { const uint8_t* p = &px[((size_t)(top + y * scale) * w + (size_t)(x * scale)) * 4]; int d = 0; for (int k = 0; k < 3; k++) d = std::max(d, std::abs(p[k] - (int)(c >> (16 - 8 * k) & 255))); worst = std::max(worst, d); if ((d > 8 || p[3] != 255) && !wrong++) { char s[99]; snprintf(s, 99, "%g,%g is %d %d %d %d, not %06x", x, y, p[0], p[1], p[2], p[3], c); first = s; } };
    at(5, 5, 0xff0000); at(38, 38, 0xff0000); at(cw - 6, 5, 0x00ff00); at(20, ch - 20, 0x0000ff); at(cw - 20, ch - 20, 0xffff00); at(45, 20, 0x808080);
    for (int i = 0; i < 16; i++) at(68 + i * 16, 70, i * 17 * 0x010101);
    for (int i = 0; i < 8; i++) at(68 + i * 16, 100, swatch[i]);
    printf("  %s %dx%d, the largest colour difference %d\n", what, w, h, worst);
    same(w, cw * scale, "width"); ok(top >= 0 && top < 60 * scale, "height"); ok(!wrong, std::string(what) + ": " + std::to_string(wrong) + " wrong points, " + first);
}
static bool locked() { NSDictionary* d = CFBridgingRelease(CGSessionCopyCurrentDictionary()); return [d[@"CGSSessionScreenIsLocked"] boolValue]; }
int main(int, char** a) {
    @autoreleasepool {
        setvbuf(stdout, nullptr, _IOLBF, 0); lib = dlopen(a[1], RTLD_NOW); if (!lib) { printf("%s\nRESULT=FAIL\n", dlerror()); return 1; }
        [NSApplication sharedApplication]; [NSApp setActivationPolicy:NSApplicationActivationPolicyRegular]; [NSApp finishLaunching];
        CGLPixelFormatAttribute fa[] = {kCGLPFAAccelerated, kCGLPFAColorSize, (CGLPixelFormatAttribute)24, (CGLPixelFormatAttribute)0}; CGLPixelFormatObj pf; GLint n; CGLContextObj cx; CGLChoosePixelFormat(fa, &pf, &n); CGLCreateContext(pf, nullptr, &cx); CGLSetCurrentContext(cx);
        NSWindow* w = [[NSWindow alloc] initWithContentRect:NSMakeRect(80, 200, 640, 400) styleMask:NSWindowStyleMaskTitled | NSWindowStyleMaskMiniaturizable | NSWindowStyleMaskClosable | NSWindowStyleMaskResizable backing:NSBackingStoreBuffered defer:NO];
        w.title = @"GMScreenCapture pattern"; w.releasedWhenClosed = NO; GSCPattern* v = [GSCPattern new]; w.contentView = v; [w orderFront:nil];
        NSTimer* t = [NSTimer scheduledTimerWithTimeInterval:1 / 60.0 repeats:YES block:^(NSTimer*) { v.count++; [v setNeedsDisplayInRect:NSMakeRect(60, 150, 192, 16)]; }];
        wait(1);
        const int perm = (int)c0("screen_capture_get_permission"); printf("  %s, backend %g, permission %d, locked or asleep: %d\n", sym<char*()>("screen_capture_get_version")(), c0("screen_capture_get_backend"), perm, locked());
        for (int f = 0; f < 6; f++) { const double h = c1("screen_capture_supports", f); printf("  feature %d: %g %s\n", f, h, last().c_str()); }
        if (perm == 2) { same(start("screen_capture_start_monitor", 1), -4, "a monitor without the permission"); same(start("screen_capture_start_window", 3), -4, "another window without the permission"); }
        static uint8_t list[131072]; sym<double(double, char*, double)>("screen_capture_get_windows")(1, (char*)list, sizeof list); int lc[2]; memcpy(lc, list, 8); same(lc[0], 0, "windows"); ok(lc[1] > 0, "windows"); sym<double(char*, double)>("screen_capture_get_monitors")((char*)list, sizeof list); memcpy(lc, list, 8); ok(lc[0] == 0 && lc[1] > 0, "monitors");
        if (@available(macOS 14.4, *)) {
            const double scale = w.backingScaleFactor; int c = start("screen_capture_start_window", w.windowNumber); ok(c > 0, "own window " + last()); NSDate* asked = NSDate.date; wait(30, ^bool { return types[0] || types[5]; });
            printf("  the first picture took %.2f s, state %g\n", -asked.timeIntervalSinceNow, c1("screen_capture_get_state", c));
            if (!types[0] && !types[5] && locked()) { skipped++; printf("  NOT CHECKED: this window (the screen is locked, and macOS draws nothing at times then)\n"); }
            else if (ok(types[0], "Started")) {
                wait(0.5); check(c, 640, 400, scale, "this window");
                if (locked()) { skipped++; printf("  NOT CHECKED: a change of size and live pictures (the screen is locked, macOS draws no window then)\n"); }
                else { [w setContentSize:NSMakeSize(500, 300)]; wait(4, ^bool { return types[1] > 0; }); ok(types[1], "Resized"); wait(0.7); check(c, 500, 300, scale, "after a change of size"); }
                static uint8_t ib[4096]; NSDate* s = NSDate.date; while (s.timeIntervalSinceNow > -2) { wait(0.004); if (c2("__screen_capture_poll", c, 0) == 1) { int a1, b1; look(c, a1, b1); } } (void)ib;
                [w miniaturize:nil]; wait(5, ^bool { return types[2] > 0; }); ok(types[2], "Minimised"); [w deminiaturize:nil]; wait(5, ^bool { return types[3] > 0; }); ok(types[3], "Restored");
                types[2] = 0; [w orderOut:nil]; wait(5, ^bool { return types[2] > 0; }); ok(types[2], "a hidden window counts as minimised");
                skipped++; printf("  NOT CHECKED: Ended (a program's own closed window stays known to macOS until the program drops it)\n");
            }
            same(c1("screen_capture_stop", c), 0, "stop");
        } else { skipped++; }
        [t invalidate]; c0("screen_capture_shutdown"); wait(0.3);
        printf("%d passed, %d failed, %d not checked\nRESULT=%s\n", good, bad, skipped, bad ? "FAIL" : "PASS");
    }
    return bad != 0;
}
