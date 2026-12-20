// The autotest's helper on macOS: another program with one window that shows the test pattern (demo_pattern in scr_gsc_demo). The game
// writes "<n> <command> end" into gmscreencapture_autotest_req.txt in its save folder, this answers "<n> ok ... end" in ..._res.txt.
// Same commands as tools/windows/gsc_helper.ps1 and tools/linux/gsc_helper.py. Places are in the desktop's points, top left (as CGWindowList);
// the tests need a screen with a scale of 1. It needs no permission: it only shows windows. "note <text>" shows a second small window with
// a line for the person at the Mac (the system's picker needs their click); "pick" and "cancel" only answer "ok person".
// "close" ends the window for good by starting this program again in the same process: AppKit keeps a closed window known to the
// window server (off screen, like a hidden one) for as long as anything holds it, and a person's closed window is gone.
//   tools/mac/gsc_helper.sh builds it.   open -n GscHelper.app --args <save folder> [minutes]
#import <AppKit/AppKit.h>
#include <unistd.h>
#include <string>
#include <vector>

static const uint32_t swatch[] = {0xc86432, 0x0a141e, 0xfaf0e6, 0x8000ff, 0x008080, 0xff8000, 0x404040, 0x010203};

@interface GscPattern : NSView
@property int count;
@end
@implementation GscPattern
- (BOOL)isFlipped { return YES; }
- (BOOL)isOpaque { return YES; }
- (void)drawRect:(NSRect)r {
    const int w = (int)self.bounds.size.width, h = (int)self.bounds.size.height;
    auto box = [](int x, int y, int bw, int bh, uint32_t c) {
        [[NSColor colorWithSRGBRed:(c >> 16) / 255.0 green:(c >> 8 & 255) / 255.0 blue:(c & 255) / 255.0 alpha:1] setFill];
        NSRectFill(NSMakeRect(x, y, bw, bh));
    };
    box(0, 0, w, h, 0x808080);
    box(0, 0, 40, 40, 0xff0000); box(w - 40, 0, 40, 40, 0x00ff00); box(0, h - 40, 40, 40, 0x0000ff); box(w - 40, h - 40, 40, 40, 0xffff00);
    for (int i = 0; i < 16; i++) box(60 + i * 16, 60, 16, 20, i * 17 * 0x010101);
    for (int i = 0; i < 8; i++) box(60 + i * 16, 90, 16, 20, swatch[i]);
    for (int i = 0; i < 64; i++) box(60 + i, 120, 1, 20, i % 2 ? 0 : 0xffffff);
    for (int i = 0; i < 16; i++) box(60 + i * 12, 150, 12, 16, _count >> i & 1 ? 0xffffff : 0);
}
@end

// a window without a title bar can't become the key window by itself, and can't be minimised without these
@interface GscWindow : NSWindow
@end
@implementation GscWindow
- (BOOL)canBecomeKeyWindow { return YES; }
- (BOOL)canBecomeMainWindow { return YES; }
@end

static GscWindow* win;
static GscPattern* view;
static NSWindow* note;
static CGPoint before;
static bool moved;

static CGFloat top() { return NSScreen.screens[0].frame.size.height; }  // desktop points are counted down from the top of the first screen
static NSRect to_ns(double x, double y, double w, double h) { return NSMakeRect(x, top() - y - h, w, h); }
static std::string place() {
    const NSRect f = win.frame, c = [win contentRectForFrameRect:f];
    char s[160];
    snprintf(s, sizeof s, "ok %d %d %d %d %d %d %d %d", (int)f.origin.x, (int)(top() - f.origin.y - f.size.height), (int)f.size.width, (int)f.size.height,
             (int)c.origin.x, (int)(top() - c.origin.y - c.size.height), (int)c.size.width, (int)c.size.height);
    return s;
}
static void pump(double s) {
    NSDate* end = [NSDate dateWithTimeIntervalSinceNow:s];
    while (end.timeIntervalSinceNow > 0) {
        @autoreleasepool {
            NSEvent* e = [NSApp nextEventMatchingMask:NSEventMaskAny untilDate:[NSDate dateWithTimeIntervalSinceNow:0.005] inMode:NSDefaultRunLoopMode dequeue:YES];
            if (e) [NSApp sendEvent:e];
        }
    }
}
static void make(bool titled) {
    const NSWindowStyleMask m = NSWindowStyleMaskMiniaturizable | (titled ? NSWindowStyleMaskTitled | NSWindowStyleMaskClosable : NSWindowStyleMaskBorderless);
    if (win && win.styleMask == m) return;
    const NSRect was = win ? [win contentRectForFrameRect:win.frame] : NSMakeRect(60, 300, 640, 400);
    if (win) { [win orderOut:nil]; [win close]; }
    win = [[GscWindow alloc] initWithContentRect:was styleMask:m backing:NSBackingStoreBuffered defer:NO];
    win.title = @"GMScreenCapture pattern";
    win.releasedWhenClosed = NO;
    win.hasShadow = titled;
    view = [GscPattern new];
    win.contentView = view;
}
static std::string run(const std::vector<std::string>& p) {
    const std::string& c = p[0];
    auto n = [&](size_t i) { return i < p.size() ? atof(p[i].c_str()) : 0.0; };
    if (c == "ping") return "ok";
    if (c == "show" || c == "frame") {
        make(c == "frame");
        if (win.miniaturized) [win deminiaturize:nil];
        win.level = NSNormalWindowLevel;
        // "frame": the window with its title bar starts at x, y; "show": the pattern does
        NSRect r = to_ns(n(1), n(2), n(3), n(4));
        if (c == "frame") {
            const NSRect f = [win frameRectForContentRect:NSMakeRect(0, 0, n(3), n(4))];
            r = NSMakeRect(n(1), top() - n(2) - f.size.height, f.size.width, f.size.height);
        }
        [win setFrame:(c == "frame" ? r : [win frameRectForContentRect:r]) display:YES];
        [win orderFrontRegardless];
        pump(0.6);
        return place();
    }
    if (c == "fill") {
        make(false);
        win.level = NSMainMenuWindowLevel + 1;  // over the menu bar and the Dock: the whole monitor is the pattern
        [win setFrame:NSScreen.screens[0].frame display:YES];
        [win orderFrontRegardless];
        pump(0.8);
        return place();
    }
    // in front at the normal level: the extension lists only normal windows (CGWindowList layer 0), as a person's programs are
    if (c == "front") { win.level = NSNormalWindowLevel; [win orderFrontRegardless]; pump(0.3); return "ok"; }
    if (c == "minimise") { [win miniaturize:nil]; pump(1.0); return win.miniaturized ? "ok" : "no not-minimised"; }
    if (c == "restore") { [win deminiaturize:nil]; [win orderFrontRegardless]; pump(1.0); return "ok"; }
    if (c == "close") { [win orderOut:nil]; [win close]; pump(0.3); return "ok"; }
    if (c == "private") { win.sharingType = n(1) == 1 ? NSWindowSharingNone : NSWindowSharingReadOnly; pump(0.2); return "ok"; }
    if (c == "pointer") {
        if (p.size() > 1 && p[1] == "back") {
            if (moved) CGWarpMouseCursorPosition(before);
            moved = false;
            win.level = NSNormalWindowLevel;
            return "ok";
        }
        [win orderFrontRegardless];
        if (!moved) { CGEventRef e = CGEventCreate(nullptr); before = CGEventGetLocation(e); CFRelease(e); }
        moved = true;
        const NSRect c2 = [win contentRectForFrameRect:win.frame];
        CGWarpMouseCursorPosition(CGPointMake(c2.origin.x + n(1), top() - c2.origin.y - c2.size.height + n(2)));
        pump(0.4);
        return "ok shown";
    }
    if (c == "where") {
        const NSRect c2 = [win contentRectForFrameRect:win.frame];
        CGEventRef e = CGEventCreate(nullptr); const CGPoint at = CGEventGetLocation(e); CFRelease(e);
        const bool there = std::abs(at.x - (c2.origin.x + n(1))) < 1 && std::abs(at.y - (top() - c2.origin.y - c2.size.height + n(2))) < 1;
        return there ? "ok there" : "ok moved";
    }
    if (c == "note") {
        std::string text;
        for (size_t i = 1; i < p.size(); i++) text += (i > 1 ? " " : "") + p[i];
        if (text.empty()) { [note orderOut:nil]; return "ok"; }
        if (!note) {
            note = [[NSWindow alloc] initWithContentRect:NSMakeRect(760, 120, 560, 120) styleMask:NSWindowStyleMaskTitled backing:NSBackingStoreBuffered defer:NO];
            note.title = @"GMScreenCapture note";
            note.releasedWhenClosed = NO;
            note.level = NSFloatingWindowLevel;
            note.sharingType = NSWindowSharingNone;  // never offered in the system's picker, never in a picture
            NSTextField* t = [NSTextField wrappingLabelWithString:@""];
            t.font = [NSFont systemFontOfSize:20];
            t.frame = NSMakeRect(16, 10, 528, 100);
            [note.contentView addSubview:t];
        }
        ((NSTextField*)note.contentView.subviews[0]).stringValue = [NSString stringWithUTF8String:text.c_str()];
        [note orderFrontRegardless];
        pump(0.2);
        return "ok";
    }
    if (c == "pick" || c == "cancel" || c == "hangup") return "ok person";  // only a person can answer the system's picker
    if (c == "game") return "ok";
    return "no";
}

int main(int argc, char** argv) {
    @autoreleasepool {
        setvbuf(stdout, nullptr, _IOLBF, 0);
        NSString* save = argc > 1 ? @(argv[1]) : [@"~/Library/Application Support/com.yoyogames.macyoyorunner" stringByExpandingTildeInPath];
        const double minutes = argc > 2 ? atof(argv[2]) : 10;
        const double until = argc > 4 ? atof(argv[4]) : NSDate.date.timeIntervalSince1970 + minutes * 60;
        [NSFileManager.defaultManager createDirectoryAtPath:save withIntermediateDirectories:YES attributes:nil error:nil];
        NSString* req = [save stringByAppendingPathComponent:@"gmscreencapture_autotest_req.txt"];
        NSString* res = [save stringByAppendingPathComponent:@"gmscreencapture_autotest_res.txt"];
        [NSApplication sharedApplication];
        [NSApp setActivationPolicy:NSApplicationActivationPolicyRegular];
        [NSApp finishLaunching];
        NSDate* end = [NSDate dateWithTimeIntervalSince1970:until];
        NSDate* next = NSDate.date;
        std::string last = argc > 3 ? argv[3] : "";
        if (argc <= 3) make(false);  // started again after "close": no window until one is asked for
        while (end.timeIntervalSinceNow > 0) {
            @autoreleasepool {
                if (next.timeIntervalSinceNow <= 0) {  // 60 pictures a second, each one a new number
                    next = [next dateByAddingTimeInterval:1 / 60.0];
                    if (next.timeIntervalSinceNow < -0.1) next = NSDate.date;
                    if (view) { view.count++; [view setNeedsDisplayInRect:NSMakeRect(60, 150, 192, 16)]; [view displayIfNeeded]; }
                }
                NSEvent* e = [NSApp nextEventMatchingMask:NSEventMaskAny untilDate:[NSDate dateWithTimeIntervalSinceNow:0.002] inMode:NSDefaultRunLoopMode dequeue:YES];
                if (e) [NSApp sendEvent:e];
                NSString* s = [NSString stringWithContentsOfFile:req encoding:NSUTF8StringEncoding error:nil];
                if (!s) continue;
                std::vector<std::string> p;
                for (NSString* w in [s componentsSeparatedByCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet])
                    if (w.length) p.push_back(w.UTF8String);
                if (p.size() < 3 || p.back() != "end" || p[0] == last) continue;
                last = p[0];
                if (p[1] == "quit") break;
                if (!win && p[1] != "ping" && p[1] != "note") make(false);
                std::string a = run(std::vector<std::string>(p.begin() + 1, p.end() - 1));
                printf("%s -> %s\n", s.UTF8String, a.c_str());
                NSString* tmp = [res stringByAppendingString:@".tmp"];
                [[NSString stringWithFormat:@"%s %s end", last.c_str(), a.c_str()] writeToFile:tmp atomically:NO encoding:NSUTF8StringEncoding error:nil];
                rename(tmp.fileSystemRepresentation, res.fileSystemRepresentation);
                if (p[1] == "close") {
                    char u[32];
                    snprintf(u, sizeof u, "%.0f", until);
                    std::string self = NSBundle.mainBundle.executablePath.UTF8String, folder = save.UTF8String;
                    execl(self.c_str(), self.c_str(), folder.c_str(), "10", last.c_str(), u, (char*)nullptr);
                    printf("could not start again\n");
                }
            }
        }
        if (moved) CGWarpMouseCursorPosition(before);
    }
    return 0;
}
