// Tests the finished library without GameMaker: opens it like the runner does, calls the same exported functions, makes a small "surface"
// of its own (Direct3D 11 or OpenGL) and looks at the pixels. Captures only the pattern window of tools/*/gsc_helper.
//   lib_test <library> <folder of the helper's req/res files> [picker|fake] [cost] [only: no windows and monitors] [blink: the pointer on and off 80 times] [rate: pictures that come, 10 times 2 s, then stop]
// Windows: cl /std:c++17 /EHsc /O2 lib_test.cpp d3d11.lib user32.lib      Linux: clang++ -std=c++17 -O2 lib_test.cpp -lGL -lX11 -ldl
#include <chrono>
#include <cmath>
#include <cstdint>
#include <cstdio>
#include <cstring>
#include <fstream>
#include <functional>
#include <sstream>
#include <string>
#include <thread>
#include <vector>
#if defined(_WIN32)
#define NOMINMAX
#include <windows.h>
#include <d3d11.h>
#include <dbghelp.h>
#include <tlhelp32.h>
#include <atomic>
#else
#define GL_GLEXT_PROTOTYPES
#include <GL/gl.h>
#include <GL/glext.h>
#include <GL/glx.h>
#include <dlfcn.h>
#endif

using Bytes = std::vector<uint8_t>;
static int g_good = 0, g_bad = 0, g_skipped = 0;
static double now() { return std::chrono::duration<double, std::milli>(std::chrono::steady_clock::now().time_since_epoch()).count(); }
static bool ok(bool good, const std::string& what) {
    good ? g_good++ : g_bad++;
    if (!good) printf("FAILED %s\n", what.c_str());
    return good;
}
static void same(double got, double want, const std::string& what) { ok(got == want, what + ": " + std::to_string(got) + ", not " + std::to_string(want)); }
static void skip(const std::string& s) { g_skipped++; printf("  not checked: %s\n", s.c_str()); }

// ------------------------------------------------------------------------------------------------ the library
static void* g_lib;
template <class F>
static F* sym(const char* n) {
    const std::string full = std::string("__EXT_NATIVE__") + n;
#if defined(_WIN32)
    F* f = reinterpret_cast<F*>(GetProcAddress((HMODULE)g_lib, full.c_str()));
#else
    F* f = reinterpret_cast<F*>(dlsym(g_lib, full.c_str()));
#endif
    if (!f) { printf("missing %s\n", full.c_str()); exit(2); }
    return f;
}
static double call0(const char* n) { return sym<double()>(n)(); }
static double call1(const char* n, double a) { return sym<double(double)>(n)(a); }
static double call2(const char* n, double a, double b) { return sym<double(double, double)>(n)(a, b); }
static std::string last() { return sym<char*()>("screen_capture_last_error")(); }

struct Reader {
    const uint8_t* p;
    template <class T> T get() { T v; std::memcpy(&v, p, sizeof v); p += sizeof v; return v; }
    bool flag() { return *p++ != 0; }
    std::string str() { const uint32_t n = get<uint32_t>(); std::string s((const char*)p, n); p += n + 1; return s; }
};
struct Event { uint64_t who; int type, capture, error; std::string message; int w, h; };
static std::vector<Event> g_events;
static std::string g_pdb;  // where the library's symbols may be
#if defined(_WIN32)
static std::atomic<double> g_alive{0};
#endif
static void pump() {
#if defined(_WIN32)
    g_alive = now();
#endif
    static Bytes b(1 << 16);
    const int n = (int)sym<double(char*, double)>("GMScreenCapture_invocation_handler")((char*)b.data(), (double)b.size());
    Reader r{b.data() + 3};  // an array: tag, how many, the packets
    while (r.p < b.data() + n) {
        Event e{};
        e.who = r.get<uint64_t>();
        if (*r.p++ != 1) continue;  // the callback is given back
        r.p += 1 + 2 + 1 + 4;       // an array of one typed struct
        e.type = r.get<int>(); e.capture = r.get<int>(); e.error = r.get<int>(); e.message = r.str(); e.w = r.get<int>(); e.h = r.get<int>();
        g_events.push_back(e);
        if (e.type == 5) printf("  Failed: %d %s\n", e.error, e.message.c_str());
    }
}
static bool heard(int type) { for (auto& e : g_events) if (e.type == type) return true; return false; }
#if defined(_WIN32)
// Where every thread of a program is. Also by hand, for a game that hangs: lib_test.exe stacks <process id> <folder of the .pdb>
static void stacks(HANDLE p, DWORD pid, const std::string& symbols) {
    SymSetOptions(SYMOPT_UNDNAME | SYMOPT_DEFERRED_LOADS | SYMOPT_LOAD_LINES);
    SymInitialize(p, symbols.c_str(), TRUE);
    const HANDLE all = CreateToolhelp32Snapshot(TH32CS_SNAPTHREAD, 0);
    THREADENTRY32 e{sizeof e};
    for (BOOL more = Thread32First(all, &e); more; more = Thread32Next(all, &e)) {
        if (e.th32OwnerProcessID != pid || e.th32ThreadID == GetCurrentThreadId()) continue;
        const HANDLE t = OpenThread(THREAD_ALL_ACCESS, FALSE, e.th32ThreadID);
        SuspendThread(t);
        alignas(16) CONTEXT c{};
        c.ContextFlags = CONTEXT_FULL;
        GetThreadContext(t, &c);
        std::vector<DWORD64> at;
        STACKFRAME64 f{};
        f.AddrPC = {c.Rip, 0, AddrModeFlat}; f.AddrStack = {c.Rsp, 0, AddrModeFlat}; f.AddrFrame = {c.Rbp, 0, AddrModeFlat};
        while (at.size() < 40 && StackWalk64(IMAGE_FILE_MACHINE_AMD64, p, t, &f, &c, nullptr, SymFunctionTableAccess64, SymGetModuleBase64, nullptr) && f.AddrPC.Offset) at.push_back(f.AddrPC.Offset);
        ResumeThread(t);
        printf("thread %lu\n", e.th32ThreadID);
        for (DWORD64 a : at) {
            alignas(SYMBOL_INFO) char room[sizeof(SYMBOL_INFO) + 400]{};
            auto* s = (SYMBOL_INFO*)room; s->SizeOfStruct = sizeof(SYMBOL_INFO); s->MaxNameLen = 399;
            DWORD64 off = 0; DWORD col = 0; IMAGEHLP_LINE64 l{sizeof l}; IMAGEHLP_MODULE64 m{sizeof m};
            SymGetModuleInfo64(p, a, &m);
            const bool named = SymFromAddr(p, a, &off, s), line = SymGetLineFromAddr64(p, a, &col, &l);
            printf("  %s!%s+%llx %lu\n", m.ModuleName, named ? s->Name : "?", (unsigned long long)off, line ? l.LineNumber : 0);
        }
    }
}
// No step takes 40 s without a look at the events: then something hangs. Says where every thread is, and ends the test
static void watchdog() {
    g_alive = now();
    std::thread([] {
        while (now() - g_alive < 40000) Sleep(500);
        printf("HANGS\n");
        stacks(GetCurrentProcess(), GetCurrentProcessId(), g_pdb);
        printf("RESULT=FAIL\n");
        fflush(stdout);
        TerminateProcess(GetCurrentProcess(), 3);
    }).detach();
}
#endif
static void wait(double ms, const std::function<bool()>& until = nullptr) {
    for (const double t = now(); now() - t < ms && !(until && until());) {
#if defined(_WIN32)
        MSG m;
        while (PeekMessage(&m, nullptr, 0, 0, PM_REMOVE)) DispatchMessage(&m);
#endif
        pump();
        std::this_thread::sleep_for(std::chrono::milliseconds(3));
    }
}

struct Options { double fps = -1; int pointer = 0; bool part = false; int x = 0, y = 0, w = 0, h = 0; bool hdr = false; };
static int start(const char* fn, double id, const Options& o) {
    Bytes b;
    auto put = [&](const auto& v) { b.insert(b.end(), (const uint8_t*)&v, (const uint8_t*)&v + sizeof v); };
    auto opt = [&](bool there, const auto& v) { b.push_back(there); if (there) put(v); };
    if (std::string(fn).find("picker") != std::string::npos) put((int)id); else put(id);
    b.push_back(1);
    opt(o.fps >= 0 || o.fps < -1, o.fps);
    opt(true, (uint8_t)o.pointer);
    opt(o.part, o.x); opt(o.part, o.y); opt(o.part, o.w); opt(o.part, o.h);
    opt(o.hdr, (uint8_t)1);
    put((uint64_t)77);
    return (int)sym<double(char*, double)>(fn)((char*)b.data(), (double)b.size());
}
struct WindowInfo { double id; std::string title, app; int x, y, w, h; bool minimised, own; };
static std::vector<WindowInfo> windows(bool own) {
    static Bytes b(1 << 17);
    sym<double(double, char*, double)>("screen_capture_get_windows")(own, (char*)b.data(), (double)b.size());
    Reader r{b.data()};
    ok(r.get<int>() == 0, "windows");
    r.get<int>();
    std::vector<WindowInfo> v(r.get<uint32_t>());
    for (auto& w : v) { w.id = r.get<double>(); w.title = r.str(); w.app = r.str(); w.x = r.get<int>(); w.y = r.get<int>(); w.w = r.get<int>(); w.h = r.get<int>(); w.minimised = r.flag(); w.own = r.flag(); }
    return v;
}
struct MonitorInfo { double id; std::string name; int x, y, w, h; double scale, rate; bool primary, hdr; };
static std::vector<MonitorInfo> monitors() {
    static Bytes b(1 << 14);
    sym<double(char*, double)>("screen_capture_get_monitors")((char*)b.data(), (double)b.size());
    Reader r{b.data()};
    ok(r.get<int>() == 0, "monitors");
    r.get<int>();
    std::vector<MonitorInfo> v(r.get<uint32_t>());
    for (auto& m : v) { m.id = r.get<double>(); m.name = r.str(); m.x = r.get<int>(); m.y = r.get<int>(); m.w = r.get<int>(); m.h = r.get<int>(); m.scale = r.get<double>(); m.rate = r.get<double>(); m.primary = r.flag(); m.hdr = r.flag(); }
    return v;
}
struct Info { int error, state, kind; std::string name; int sw, sh, x, y, w, h; bool hdr; double pictures, shown, skipped, fps, game_ms, thread_ms; bool gpu; };
static Info info(int cap) {
    Bytes b(4096);
    sym<double(double, char*, double)>("screen_capture_get_info")(cap, (char*)b.data(), (double)b.size());
    Reader r{b.data()};
    Info i{};
    i.error = r.get<int>(); i.state = r.get<int>(); i.kind = r.get<int>(); i.name = r.str(); i.sw = r.get<int>(); i.sh = r.get<int>();
    i.x = r.get<int>(); i.y = r.get<int>(); i.w = r.get<int>(); i.h = r.get<int>(); i.hdr = r.flag(); i.pictures = r.get<double>(); i.shown = r.get<double>();
    i.skipped = r.get<double>(); i.fps = r.get<double>(); i.game_ms = r.get<double>(); i.thread_ms = r.get<double>(); i.gpu = r.flag();
    return i;
}

// ------------------------------------------------------------------------------------------------ a surface
struct Shot {
    int w = 0, h = 0;
    Bytes px;
    const uint8_t* at(int x, int y) const { static const uint8_t none[4] = {}; return x < 0 || y < 0 || x >= w || y >= h ? none : &px[((size_t)y * w + x) * 4]; }
    bool is(int x, int y, uint32_t rgb, int slack = 1) const {
        const uint8_t* c = at(x, y);
        return std::abs(c[0] - (int)(rgb >> 16)) <= slack && std::abs(c[1] - (int)(rgb >> 8 & 255)) <= slack && std::abs(c[2] - (int)(rgb & 255)) <= slack && c[3] == 255;
    }
    std::string text(int x, int y) const { const uint8_t* c = at(x, y); char s[60]; snprintf(s, sizeof s, "(%d,%d)=%d %d %d %d", x, y, c[0], c[1], c[2], c[3]); return s; }
};
#if defined(_WIN32)
static ID3D11Device* g_dev;
static ID3D11DeviceContext* g_ctx;
static void graphics() {
    // a window of its own, like a game: the system's picker belongs to one
    ShowWindow(CreateWindowExW(0, L"STATIC", L"GMScreenCapture library test", WS_OVERLAPPEDWINDOW, 1500, 900, 400, 200, nullptr, nullptr, nullptr, nullptr), SW_SHOWNOACTIVATE);
    D3D11CreateDevice(nullptr, D3D_DRIVER_TYPE_HARDWARE, nullptr, 0, nullptr, 0, D3D11_SDK_VERSION, &g_dev, nullptr, &g_ctx);
    same(call2("__screen_capture_set_graphics", (double)(uintptr_t)g_dev, (double)(uintptr_t)g_ctx), 0, "set_graphics " + last());
}
struct Surface {
    ID3D11Texture2D *t = nullptr, *s = nullptr; ID3D11RenderTargetView* v = nullptr; int w, h;
    Surface(int ww, int hh) : w(ww), h(hh) {
        D3D11_TEXTURE2D_DESC d{}; d.Width = w; d.Height = h; d.MipLevels = d.ArraySize = 1; d.Format = DXGI_FORMAT_R8G8B8A8_UNORM; d.SampleDesc.Count = 1; d.BindFlags = D3D11_BIND_RENDER_TARGET | D3D11_BIND_SHADER_RESOURCE;
        g_dev->CreateTexture2D(&d, nullptr, &t); g_dev->CreateRenderTargetView(t, nullptr, &v);
        d.BindFlags = 0; d.Usage = D3D11_USAGE_STAGING; d.CPUAccessFlags = D3D11_CPU_ACCESS_READ; g_dev->CreateTexture2D(&d, nullptr, &s);
    }
    ~Surface() { t->Release(); s->Release(); v->Release(); }
    void target() { g_ctx->OMSetRenderTargets(1, &v, nullptr); }
    Shot read() {
        Shot o; o.w = w; o.h = h; o.px.resize((size_t)w * h * 4);
        g_ctx->CopyResource(s, t); D3D11_MAPPED_SUBRESOURCE m; g_ctx->Map(s, 0, D3D11_MAP_READ, 0, &m);
        for (int y = 0; y < h; y++) std::memcpy(&o.px[(size_t)y * w * 4], (uint8_t*)m.pData + (size_t)y * m.RowPitch, (size_t)w * 4);
        g_ctx->Unmap(s, 0); return o;
    }
};
#else
static void graphics() {
    Display* d = XOpenDisplay(nullptr);
    int a[] = {GLX_DRAWABLE_TYPE, GLX_PBUFFER_BIT, GLX_RED_SIZE, 8, None}, n = 0, p[] = {GLX_PBUFFER_WIDTH, 16, GLX_PBUFFER_HEIGHT, 16, None};
    GLXFBConfig* c = glXChooseFBConfig(d, DefaultScreen(d), a, &n);
    glXMakeCurrent(d, glXCreatePbuffer(d, c[0], p), glXCreateNewContext(d, c[0], GLX_RGBA_TYPE, nullptr, True));
    printf("  %s\n", glGetString(GL_RENDERER));
    same(call2("__screen_capture_set_graphics", 0, 0), 0, "set_graphics");
}
struct Surface {
    GLuint t = 0, f = 0; int w, h;
    Surface(int ww, int hh) : w(ww), h(hh) {
        glGenTextures(1, &t); glBindTexture(GL_TEXTURE_2D, t); glTexImage2D(GL_TEXTURE_2D, 0, GL_RGBA8, w, h, 0, GL_RGBA, GL_UNSIGNED_BYTE, nullptr);
        glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_NEAREST); glBindTexture(GL_TEXTURE_2D, 0);
        glGenFramebuffers(1, &f); target(); glFramebufferTexture2D(GL_FRAMEBUFFER, GL_COLOR_ATTACHMENT0, GL_TEXTURE_2D, t, 0);
    }
    ~Surface() { glDeleteFramebuffers(1, &f); glDeleteTextures(1, &t); }
    void target() { glBindFramebuffer(GL_FRAMEBUFFER, f); }
    Shot read() { Shot o; o.w = w; o.h = h; o.px.resize((size_t)w * h * 4); target(); glPixelStorei(GL_PACK_ALIGNMENT, 1); glReadPixels(0, 0, w, h, GL_RGBA, GL_UNSIGNED_BYTE, o.px.data()); ok(glGetError() == 0, "OpenGL error"); return o; }
};
#endif
static Shot look(int cap) {
    const double t = now();
    while (call2("__screen_capture_poll", cap, 1) != 1 && now() - t < 3000) wait(10);
    const int w = (int)call1("screen_capture_get_width", cap), h = (int)call1("screen_capture_get_height", cap);
    if (!ok(w > 0 && h > 0, "a picture " + last())) return {};
    Surface s(w, h);
    s.target();
    same(call2("__screen_capture_draw_target", cap, 0), 0, "draw " + last());
    return s.read();
}
static int counter(const Shot& s) { int n = 0; for (int i = 0; i < 16; i++) if (s.at(66 + i * 12, 158)[0] > 127) n |= 1 << i; return n; }
static std::string g_dir;
static void keep(const Shot& s, const std::string& what) {  // a window's picture that was wrong, to look at; never a monitor's
    static int n = 0;
    if (s.px.empty() || what == "the monitor" || n >= 6) return;
    const std::string name = g_dir + "/wrong" + std::to_string(++n) + ".ppm";
    std::ofstream f(name, std::ios::binary);
    f << "P6 " << s.w << " " << s.h << " 255\n";
    for (size_t i = 0; i < s.px.size(); i += 4) f.write((const char*)&s.px[i], 3);
    printf("  %s: %s\n", what.c_str(), name.c_str());
}
static bool pattern(const Shot& s, int X, int Y, int w, int h, const std::string& what, int slack = 1) {
    static const uint32_t sw[] = {0xc86432, 0x0a141e, 0xfaf0e6, 0x8000ff, 0x008080, 0xff8000, 0x404040, 0x010203};
    int bad = 0; std::string first;
    auto is = [&](int x, int y, uint32_t c) { if (!s.is(X + x, Y + y, c, slack) && !bad++) first = s.text(X + x, Y + y); };
    for (int k = 0; k < 2; k++) { const int a = k ? 39 : 0; is(a, a, 0xff0000); is(w - 1 - a, a, 0x00ff00); is(a, h - 1 - a, 0x0000ff); is(w - 1 - a, h - 1 - a, 0xffff00); }
    is(40, 20, 0x808080); is(20, 40, 0x808080); is(w - 41, 20, 0x808080); is(20, h - 41, 0x808080); is(w / 2, h - 20, 0x808080);
    for (int i = 0; i < 16; i++) is(68 + i * 16, 70, i * 17 * 0x010101);
    for (int i = 0; i < 8; i++) is(68 + i * 16, 100, sw[i]);
    for (int i = 0; i < 64; i++) is(60 + i, 130, i % 2 ? 0 : 0xffffff);
    ok(bad == 0, what + ": " + std::to_string(bad) + " wrong points, the first " + first + " in " + std::to_string(s.w) + "x" + std::to_string(s.h));
    if (bad) keep(s, what);
    return !bad;
}

// ------------------------------------------------------------------------------------------------ the helper
static int g_n = 0;
struct Place { int x, y, w, h, cx, cy, cw, ch; } g_at{};
static std::string ask(const std::string& command, double ms = 12000) {
    const std::string req = g_dir + "/gmscreencapture_autotest_req.txt", res = g_dir + "/gmscreencapture_autotest_res.txt", n = std::to_string(++g_n);
    { std::ofstream(req) << n << " " << command << " end"; }
    std::string got;
    wait(ms, [&] { std::ifstream f(res); std::stringstream s; s << f.rdbuf(); const std::string t = s.str(); if (t.rfind(n + " ", 0) != 0 || t.find(" end") == std::string::npos) return false; got = t.substr(n.size() + 1, t.size() - n.size() - 5); return true; });
    if (got.empty()) { printf("the helper does not answer \"%s\": nothing more is looked at\n%d passed, %d failed\nRESULT=FAIL\n", command.c_str(), g_good, g_bad + 1); fflush(stdout); std::_Exit(1); }
    if (got.rfind("ok", 0) != 0) ok(false, "helper, " + command + ": " + got);
    Place p; std::istringstream i(got); std::string w;
    if (i >> w >> p.x >> p.y >> p.w >> p.h >> p.cx >> p.cy >> p.cw >> p.ch) g_at = p;
    return got;
}
static double other() { for (auto& w : windows(false)) if (w.title == "GMScreenCapture pattern") return w.id; return 0; }
static int open(const Options& o = {}) {
    g_events.clear();
    const double id = other();
    if (!ok(id != 0, "the helper's window is in the list")) return 0;
    const int c = start("screen_capture_start_window", id, o);
    ok(c > 0, "start " + last());
    wait(5000, [] { return heard(0) || heard(5); });
    ok(heard(0), "Started");
    return c;
}
static void stop(int c) { same(call1("screen_capture_stop", c), 0, "stop"); same(call1("screen_capture_get_state", c), 0, "closed"); wait(30); }
static void part(const char* name) { printf("%s\n", name); fflush(stdout); }
static void cost(int c, const char* what) {
    const double end = now() + 3000;
    int w = info(c).w, h = info(c).h;
    Surface s(w, h);
    while (now() < end) { pump(); if (call2("__screen_capture_poll", c, 0) == 1) { s.target(); call2("__screen_capture_draw_target", c, 0); } std::this_thread::sleep_for(std::chrono::milliseconds(2)); }
    const Info i = info(c);
    double best[2] = {1e9, 1e9};
    for (int r = 0; r < 8; r++) { const double t = now(); for (int i = 0; i < (r & 1 ? 60 : 0); i++) { s.target(); call2("__screen_capture_draw_target", c, 0); } s.read(); best[r & 1] = std::min(best[r & 1], now() - t); }
    printf("  %s %dx%d: %.0f a second, game's thread %.3f ms, own thread %.3f ms, one drawing with the graphics card's work %.3f ms, gpu %d\n", what, w, h, i.fps, i.game_ms, i.thread_ms, (best[1] - best[0]) / 60, i.gpu);
    ok(i.fps > 0, "pictures come");
}

int main(int n, char** a) {
#if defined(_WIN32)
    if (n > 3 && !strcmp(a[1], "stacks")) {
        const DWORD pid = (DWORD)atoi(a[2]);
        if (const HANDLE p = OpenProcess(PROCESS_ALL_ACCESS, FALSE, pid)) stacks(p, pid, a[3]);
        return 0;
    }
#endif
    if (n < 3) return 2;
    setvbuf(stdout, nullptr, _IOLBF, 1024);
    g_dir = a[2];
    bool picker = false, fake = false, bill = false, only = false, blink = false, rate = false;
    for (int i = 3; i < n; i++) { picker |= !strcmp(a[i], "picker"); fake |= !strcmp(a[i], "fake"); bill |= !strcmp(a[i], "cost"); only |= !strcmp(a[i], "only"); blink |= !strcmp(a[i], "blink"); rate |= !strcmp(a[i], "rate"); }
#if defined(_WIN32)
    setvbuf(stdout, nullptr, _IONBF, 0);
    SetProcessDpiAwarenessContext(DPI_AWARENESS_CONTEXT_PER_MONITOR_AWARE_V2);
    CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED);
    g_lib = LoadLibraryA(a[1]);
    g_pdb = a[1];
    g_pdb = g_pdb.substr(0, g_pdb.find_last_of("\\/"));
    watchdog();
#else
    g_lib = dlopen(a[1], RTLD_NOW);
    if (!g_lib) printf("%s\n", dlerror());
#endif
    if (!g_lib) { printf("no library\nRESULT=FAIL\n"); return 1; }
    part("what there is");
    graphics();
    const int backend = (int)call0("screen_capture_get_backend");
    printf("  %s, backend %d, permission %d:", sym<char*()>("screen_capture_get_version")(), backend, (int)call0("screen_capture_get_permission"));
    bool has[6];
    for (int f = 0; f < 6; f++) { has[f] = call1("screen_capture_supports", f) != 0; printf(" %d", has[f]); ok(last().empty() == has[f], "a reason"); }
    printf("\n");
    for (auto& m : monitors()) printf("  monitor %d,%d %dx%d, scale %g, %g Hz, hdr %d, primary %d\n", m.x, m.y, m.w, m.h, m.scale, m.rate, m.hdr, m.primary);
    part("wrong arguments");
    Options wrong[4]; wrong[0].fps = 1001; wrong[1].fps = NAN; wrong[1].fps = -5; wrong[2].part = true; wrong[2].w = -1; wrong[3].part = true; wrong[3].x = 5000000;
    for (auto& o : wrong) { same(start("screen_capture_start_window", 1, o), -2, "wrong option"); same(start("screen_capture_start_monitor", 1, o), -2, "wrong option"); }
    for (double id : {0.0, -1.0, 3.0, 987654321.0, 1e300, (double)NAN}) { same(start("screen_capture_start_window", id, {}), has[1] ? -6 : -1, "no such window"); same(start("screen_capture_start_monitor", id, {}), -6, "no such monitor"); }
    for (const char* f : {"screen_capture_stop", "screen_capture_get_state"}) same(call1(f, 99), f[15] == 's' && f[16] == 't' ? -3 : 0, f);
    if (ask("ping").rfind("ok", 0) != 0) { printf("no helper\nRESULT=FAIL\n"); return 1; }

    int c = 0;
    if (only) skip("windows and monitors");
    else if (has[1]) {
    part("a window");
    ask("show 60 90 800 450");
    c = open();
    { const Shot s = look(c); same(s.w, 800, "width"); same(s.h, 450, "height"); pattern(s, 0, 0, 800, 450, "the window"); const Info i = info(c); same(i.kind, 2, "kind"); ok(i.name == "GMScreenCapture pattern", "name " + i.name); wait(500); const Shot t = look(c); const int d = (counter(t) - counter(s)) & 65535; ok(d > 5 && d < 300, "it lives: " + std::to_string(d)); }
    part("a part");
    call2("screen_capture_set_max_fps", c, 0);
    auto region = [&](int x, int y, int w, int h) { return sym<double(double, double, double, double, double)>("screen_capture_set_region")(c, x, y, w, h); };
    same(region(60, 60, 256, 20), 0, "set_region"); wait(300);
    { const Shot s = look(c); same(s.w, 256, "width"); same(s.h, 20, "height"); int bad = 0; for (int i = 0; i < 16; i++) bad += !s.is(i * 16, 0, i * 17 * 0x010101) + !s.is(i * 16 + 15, 19, i * 17 * 0x010101); same(bad, 0, "the greys, to the pixel"); }
    same(region(760, 410, 500, 500), 0, "a region over the edge"); wait(300);
    { const Shot s = look(c); same(s.w, 40, "cut"); same(s.h, 40, "cut"); ok(s.is(0, 0, 0xffff00) && s.is(39, 39, 0xffff00), "the yellow corner"); }
    same(region(0, 0, 0, 0), 0, "all of it"); wait(300);
    pattern(look(c), 0, 0, 800, 450, "all of it again");
    part("fewer pictures");
    call2("screen_capture_set_max_fps", c, 10);
    { wait(1200); Surface s(800, 450); int k = 0; const double t = now(); while (now() - t < 2000) { pump(); if (call2("__screen_capture_poll", c, 0) == 1) { s.target(); call2("__screen_capture_draw_target", c, 0); k++; } std::this_thread::sleep_for(std::chrono::milliseconds(4)); } ok(k >= 15 && k <= 22, "10 a second: " + std::to_string(k) + " in 2 s"); }
    call2("screen_capture_set_max_fps", c, 0);
    part("the size changes");
    g_events.clear();
    ask("show 60 90 640 401"); wait(3000, [] { return heard(1); }); if (!ok(heard(1), "Resized")) for (auto& e : g_events) printf("  event %d of %d, %dx%d, %d %s\n", e.type, e.capture, e.w, e.h, e.error, e.message.c_str()); wait(400);
    { const Shot s = look(c); same(s.w, 640, "width"); same(s.h, 401, "height"); pattern(s, 0, 0, 640, 401, "after the change"); }
    part("with a title bar, half outside the monitor");
    // on the screen first: a window doesn't paint what is outside
    for (const char* where : {"frame 60 200 500 300", "frame -40 200 500 300"}) {
        ask(where); wait(700);
        const bool x11 = backend == 4;
        const int dx = x11 ? 0 : g_at.cx - g_at.x, dy = x11 ? 0 : g_at.cy - g_at.y;
        for (int fresh = 0; fresh < 2; fresh++) {
            const int c2 = fresh ? open() : c;
            const Shot s = look(c2);
            if (!pattern(s, dx, dy, 500, 300, std::string(fresh ? "a new capture, " : "") + where)) {
                int at = -1;
                for (int i = 0; i < s.w * s.h && at < 0; i++) if (s.is(i % s.w, i / s.w, 0xff0000, 8)) at = i;
                printf("  %dx%d, the red corner is at %d,%d and not at %d,%d\n", s.w, s.h, at < 0 ? -1 : at % s.w, at < 0 ? -1 : at / s.w, dx, dy);
            }
            if (fresh) stop(c2);
        }
    }
#if defined(_WIN32)
    if (rate) {
        auto counts = reinterpret_cast<void (*)(long long*)>(GetProcAddress((HMODULE)g_lib, "gsc_test_counts"));
        ask("show 60 90 640 400"); wait(400);
        const int r = open(); wait(1000);
        for (int k = 0; k < 10; k++) {
            long long a[3] = {}, b[3] = {}; if (counts) counts(a);
            const Shot s = look(r); const double p0 = info(r).pictures; const ULONGLONG t0 = GetTickCount64();
            wait(2000);
            const Shot e = look(r); const double p1 = info(r).pictures; const double sec = (GetTickCount64() - t0) / 1000.0; if (counts) counts(b);
            std::printf("  drew %.1f, came %.1f a second; Windows told %.1f, the thread took %.1f, of them left out %.1f\n", ((counter(e) - counter(s)) & 65535) / sec, (p1 - p0) / sec,
                        (b[0] - a[0]) / sec, (b[1] - a[1]) / sec, (b[2] - a[2]) / sec);
        }
        stop(r);
        printf("%d passed, %d failed, %d not checked\nRESULT=%s\n", g_good, g_bad, g_skipped, g_bad ? "FAIL" : "PASS");
        std::ofstream(g_dir + "/gmscreencapture_autotest_req.txt") << ++g_n << " quit end";
        return 0;
    }
#endif
    part("the pointer");
    if (has[3]) {
        ask("show 60 90 640 400"); wait(400);
        const std::string p = ask("pointer 400 250"); wait(500);
        auto marks = [&] { const Shot s = look(c); int k = 0; for (int y = 240; y < 290; y++) for (int x = 390; x < 440; x++) k += !s.is(x, y, 0x808080); return k; };
        same(marks(), 0, "no pointer");
        same(call2("screen_capture_set_pointer", c, 1), 0, "set_pointer"); wait(500);
        if (p.find("shown") != std::string::npos) { const int k = marks(); ok(k > 20 && k < 2000, "the pointer: " + std::to_string(k) + " points"); } else skip("the machine hides its pointer");
#if defined(_WIN32)
        if (blink) {
            POINT at{}, now{}; GetCursorPos(&at); int lost = 0, moved = 0; long long worst = 0;
            for (int i = 0; i < 80; i++) {
                const bool on = i % 2 != 0; call2("screen_capture_set_pointer", c, on ? 1 : 0); const ULONGLONG t = GetTickCount64(); bool right = false;
                while (!right && GetTickCount64() - t < 2000) { wait(30); right = (marks() > 20) == on; }
                GetCursorPos(&now); const bool away = now.x != at.x || now.y != at.y; moved += away; if (away) SetCursorPos(at.x, at.y);
                const long long ms = (long long)(GetTickCount64() - t); if (right && ms > worst) worst = ms;
                if (!right) { lost++; CURSORINFO ci{sizeof ci}; GetCursorInfo(&ci); std::printf("  switch %d to %d is not seen: the pointer is at %ld,%ld, not %ld,%ld, flags %lu\n", i, on, now.x, now.y, at.x, at.y, ci.flags); }
            }
            std::printf("  80 switches: %d not seen, the slowest %lld ms, the pointer was moved %d times\n", lost, worst, moved);
        }
#endif
        call2("screen_capture_set_pointer", c, 0); ask("pointer back");
    }
    part("minimised");
    g_events.clear();
    ask("minimise"); wait(3000, [] { return heard(2); }); ok(heard(2), "Minimised"); same(call1("screen_capture_get_state", c), 3, "state");
    ok(!look(c).px.empty(), "the last picture stays");
    for (auto& w : windows(false)) if (w.title == "GMScreenCapture pattern") ok(w.minimised, "minimised in the list");
    ask("restore"); wait(3000, [] { return heard(3); }); ok(heard(3), "Restored"); wait(500);
    pattern(look(c), 0, 0, g_at.cw, g_at.ch, "restored");
    part("several at once");
    { std::vector<int> v; for (int i = 0; i < 5; i++) { Options o; o.part = true; o.x = i * 20; o.y = 0; o.w = 100; o.h = 50; v.push_back(start("screen_capture_start_window", other(), o)); } wait(1500); for (int i = 0; i < 5; i++) { const Shot s = look(v[i]); ok(s.w == 100 && s.h == 50 && s.is(0, 0, i < 2 ? 0xff0000 : 0x808080), "part " + std::to_string(i)); } for (int x : v) stop(x); for (int i = 0; i < 20; i++) { const int x = start("screen_capture_start_window", other(), {}); ok(x > 0, "again"); wait(i * 5); call1("screen_capture_stop", x); } }
    part("behind another window, and closed");
    g_events.clear(); ask("close"); wait(3000, [] { return heard(4); }); ok(heard(4), "Ended"); same(call1("screen_capture_get_state", c), 4, "state"); ok(!look(c).px.empty(), "the last picture stays"); stop(c);
    } else skip("windows: " + std::string("this way of capturing has only monitors"));
    part("a monitor, only where the pattern is");
    if (has[0] && !only) {
        ask("show 60 90 640 400"); ask("front"); wait(400);
        for (auto& m : monitors()) if (g_at.cx >= m.x && g_at.cy >= m.y && g_at.cx + 640 <= m.x + m.w && g_at.cy + 400 <= m.y + m.h) {
            Options o; o.part = true; o.x = g_at.cx - m.x; o.y = g_at.cy - m.y; o.w = 640; o.h = 400; g_events.clear();
            c = start("screen_capture_start_monitor", m.id, o); ok(c > 0, "start " + last()); wait(4000, [] { return heard(0); }); wait(300);
            pattern(look(c), 0, 0, 640, 400, "the monitor"); same(info(c).sw, m.w, "the monitor's width"); same(info(c).kind, 1, "kind"); stop(c); break;
        }
    }
#if defined(_WIN32)
    if (has[1]) {
    part("a window that says no");
    ask("show 60 90 640 400"); ask("private 1"); wait(300);
    c = start("screen_capture_start_window", other(), {}); wait(1200);
    if (c > 0) { if (call2("__screen_capture_poll", c, 1) == 1) ok(!look(c).is(5, 5, 0xff0000, 60), "its picture is not shown"); stop(c); }
    ask("private 0"); wait(300);
    }
#endif
    if ((picker || fake) && has[2]) {
        part("the picker");
        ask("show 60 90 640 400");
#if defined(_WIN32)
        same(start("screen_capture_start_picker", 2, {}), -11, "not in front");
        ask("game");
#endif
        g_events.clear();
        c = start("screen_capture_start_picker", 2, {}); ok(c > 0, "start " + last()); same(call1("screen_capture_get_state", c), 1, "state"); same(start("screen_capture_start_picker", 0, {}), -7, "a second one");
        wait(2000); ask("pick", 15000); wait(8000, [] { return heard(0) || heard(5); });
        for (auto& e : g_events) if (e.type == 5) printf("  %d %s\n", e.error, e.message.c_str());
        if (ok(heard(0), "Started")) { wait(400); pattern(look(c), 0, 0, 640, 400, "what was picked"); }
        stop(c); g_events.clear(); wait(500);
#if defined(_WIN32)
        ask("game");
#endif
        c = start("screen_capture_start_picker", 0, {}); ok(c > 0, "once more " + last()); wait(2000); ask("cancel", 15000); wait(8000, [] { return heard(5); });
        ok(heard(5) && g_events.back().error == -5, "Cancelled"); stop(c);
        if (fake) {
            g_events.clear(); c = start("screen_capture_start_picker", 0, {}); wait(700); ask("pick"); wait(8000, [] { return heard(0) || heard(5); });
            if (!ok(heard(0), "Started once more")) for (auto& e : g_events) printf("  event %d: %d %s\n", e.type, e.error, e.message.c_str());
            ask("hangup"); wait(5000, [] { return heard(4); }); ok(heard(4), "ended from the desktop"); ok(!look(c).px.empty(), "the last picture stays"); stop(c);
            g_events.clear(); c = start("screen_capture_start_picker", 0, {}); stop(c); wait(600); same((double)g_events.size(), 0, "silence after stop");
        }
    }
    if (bill) {
        part("what it costs");
        ask("show 60 90 1280 720"); if (has[1]) { c = open(); cost(c, "window"); stop(c); }
        ask("fill"); ask("front"); wait(400);
        for (auto& m : monitors()) if (g_at.cx == m.x && g_at.cy == m.y && g_at.cw == m.w && g_at.ch == m.h) { c = start("screen_capture_start_monitor", m.id, {}); wait(1000); cost(c, "monitor"); stop(c); }
    }
    part("the end");
    if (has[1]) { c = start("screen_capture_start_window", other(), {}); call0("screen_capture_shutdown"); same(call1("screen_capture_get_state", c), 0, "closed by shutdown");
                  c = open(); ok(!look(c).px.empty(), "a capture after the shutdown"); stop(c); }
    std::ofstream(g_dir + "/gmscreencapture_autotest_req.txt") << ++g_n << " quit end";
    printf("%d passed, %d failed, %d not checked\nRESULT=%s\n", g_good, g_bad, g_skipped, g_bad ? "FAIL" : "PASS");
    return g_bad != 0;
}
