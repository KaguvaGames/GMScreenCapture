// Windows: the lists of monitors and windows, and which of the two ways to capture is used.
#include "gsc_win.h"

#include <dwmapi.h>
#include <dxgi1_6.h>

#include <algorithm>
#include <cmath>
#include <cwchar>

namespace gsc::win {

std::string narrow(const std::wstring& w) {
    if (w.empty()) return "";
    std::string s((size_t)std::max(0, WideCharToMultiByte(CP_UTF8, 0, w.data(), (int)w.size(), nullptr, 0, nullptr, nullptr)), '\0');
    if (!s.empty()) WideCharToMultiByte(CP_UTF8, 0, w.data(), (int)w.size(), s.data(), (int)s.size(), nullptr, nullptr);
    return s;
}

std::vector<Screen> screens() {
    std::vector<Screen> out;
    EnumDisplayMonitors(nullptr, nullptr, [](HMONITOR m, HDC, LPRECT, LPARAM p) -> BOOL {
        MONITORINFOEXW i{};
        i.cbSize = sizeof(i);
        if (GetMonitorInfoW(m, &i)) reinterpret_cast<std::vector<Screen>*>(p)->push_back({m, i.rcMonitor, i.szDevice, (i.dwFlags & MONITORINFOF_PRIMARY) != 0});
        return TRUE;
    }, (LPARAM)&out);
    return out;
}

namespace {

// Asks every active path of the display configuration; `f` gets the path and the GDI name of its source
template <class F>
void paths(F&& f) {
    UINT32 np = 0, nm = 0;
    if (GetDisplayConfigBufferSizes(QDC_ONLY_ACTIVE_PATHS, &np, &nm) != ERROR_SUCCESS) return;
    std::vector<DISPLAYCONFIG_PATH_INFO> p(np);
    std::vector<DISPLAYCONFIG_MODE_INFO> m(nm);
    if (QueryDisplayConfig(QDC_ONLY_ACTIVE_PATHS, &np, p.data(), &nm, m.data(), nullptr) != ERROR_SUCCESS) return;
    for (UINT32 i = 0; i < np; i++) {
        DISPLAYCONFIG_SOURCE_DEVICE_NAME s{};
        s.header.type = DISPLAYCONFIG_DEVICE_INFO_GET_SOURCE_NAME;
        s.header.size = sizeof(s);
        s.header.adapterId = p[i].sourceInfo.adapterId;
        s.header.id = p[i].sourceInfo.id;
        if (DisplayConfigGetDeviceInfo(&s.header) == ERROR_SUCCESS) f(p[i], std::wstring(s.viewGdiDeviceName));
    }
}
std::wstring device_of(HMONITOR m) {
    MONITORINFOEXW i{};
    i.cbSize = sizeof(i);
    return GetMonitorInfoW(m, &i) ? i.szDevice : L"";
}

}  // namespace

bool hdr_on(HMONITOR m) {
    const std::wstring dev = device_of(m);
    d3d::ComPtr<IDXGIFactory1> factory;
    if (dev.empty() || FAILED(CreateDXGIFactory1(IID_PPV_ARGS(&factory)))) return false;
    d3d::ComPtr<IDXGIAdapter1> a;
    for (UINT i = 0; factory->EnumAdapters1(i, &a) == S_OK; i++) {
        d3d::ComPtr<IDXGIOutput> o;
        for (UINT j = 0; a->EnumOutputs(j, &o) == S_OK; j++) {
            d3d::ComPtr<IDXGIOutput6> o6;
            DXGI_OUTPUT_DESC1 d{};
            if (SUCCEEDED(o.As(&o6)) && SUCCEEDED(o6->GetDesc1(&d)) && dev == d.DeviceName) return d.ColorSpace == DXGI_COLOR_SPACE_RGB_FULL_G2084_NONE_P2020;
        }
    }
    return false;
}
float white_of(HMONITOR m) {
    float white = 1;
    const std::wstring dev = device_of(m);
    paths([&](const DISPLAYCONFIG_PATH_INFO& p, const std::wstring& name) {
        if (name != dev) return;
        DISPLAYCONFIG_SDR_WHITE_LEVEL w{};
        w.header.type = DISPLAYCONFIG_DEVICE_INFO_GET_SDR_WHITE_LEVEL;
        w.header.size = sizeof(w);
        w.header.adapterId = p.targetInfo.adapterId;
        w.header.id = p.targetInfo.id;
        if (DisplayConfigGetDeviceInfo(&w.header) == ERROR_SUCCESS && w.SDRWhiteLevel > 0) white = (float)w.SDRWhiteLevel / 1000.0f;
    });
    return white;
}

HWND game_window() {
    struct Find {
        DWORD pid;
        HWND game, any;
    } f{GetCurrentProcessId(), nullptr, nullptr};
    EnumWindows([](HWND h, LPARAM p) -> BOOL {
        auto& g = *reinterpret_cast<Find*>(p);
        DWORD pid = 0;
        GetWindowThreadProcessId(h, &pid);
        if (pid != g.pid || !IsWindowVisible(h)) return TRUE;
        wchar_t cls[64] = {};
        GetClassNameW(h, cls, 64);
        if (std::wcscmp(cls, L"YYGameMakerYY") == 0) g.game = h;
        else if (!g.any) g.any = h;
        return g.game == nullptr;
    }, (LPARAM)&f);
    return f.game ? f.game : f.any;
}

}  // namespace gsc::win

namespace gsc::plat {
using namespace win;
namespace {

std::string app_of(DWORD pid) {
    const HANDLE p = OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION, FALSE, pid);
    if (!p) return "";
    wchar_t text[1024] = {};
    DWORD size = 1024;
    const BOOL got = QueryFullProcessImageNameW(p, 0, text, &size);
    CloseHandle(p);
    std::wstring s = got ? text : L"";
    const size_t slash = s.find_last_of(L'\\');
    if (slash != std::wstring::npos) s.erase(0, slash + 1);
    const size_t dot = s.find_last_of(L'.');
    if (dot != std::wstring::npos) s.erase(dot);
    return narrow(s);
}

// A window a person sees on the desktop or finds on the taskbar
bool listed(HWND h) {
    if (!IsWindowVisible(h)) return false;
    const LONG_PTR style = GetWindowLongPtrW(h, GWL_STYLE), ex = GetWindowLongPtrW(h, GWL_EXSTYLE);
    if (ex & WS_EX_TOOLWINDOW) return false;
    if ((style & WS_CAPTION) != WS_CAPTION && (ex & (WS_EX_NOACTIVATE | WS_EX_TRANSPARENT))) return false;
    DWORD cloaked = 0;  // on another virtual desktop, or a store app that sleeps
    if (SUCCEEDED(DwmGetWindowAttribute(h, DWMWA_CLOAKED, &cloaked, sizeof(cloaked))) && cloaked) return false;
    wchar_t cls[64] = {};
    GetClassNameW(h, cls, 64);
    for (const wchar_t* shell : {L"Progman", L"WorkerW", L"Shell_TrayWnd", L"Shell_SecondaryTrayWnd", L"Windows.UI.Core.CoreWindow"})
        if (std::wcscmp(cls, shell) == 0) return false;
    return true;
}

struct Listing {
    std::vector<Window>* out;
    bool own;
};
BOOL CALLBACK list_proc(HWND h, LPARAM lp) {
    auto& l = *reinterpret_cast<Listing*>(lp);
    DWORD pid = 0;
    GetWindowThreadProcessId(h, &pid);
    const bool own = pid == GetCurrentProcessId();
    if ((own && !l.own) || !listed(h)) return TRUE;
    Window w{};
    w.id = (double)(UINT_PTR)h;
    w.is_own = own;
    w.is_minimised = IsIconic(h) != FALSE;
    RECT r{};
    if (w.is_minimised) {
        WINDOWPLACEMENT p{};
        p.length = sizeof(p);
        if (GetWindowPlacement(h, &p)) r = p.rcNormalPosition;
    } else if (FAILED(DwmGetWindowAttribute(h, DWMWA_EXTENDED_FRAME_BOUNDS, &r, sizeof(r))))
        GetWindowRect(h, &r);
    w.x = r.left;
    w.y = r.top;
    w.width = r.right - r.left;
    w.height = r.bottom - r.top;
    if (w.width < 2 || w.height < 2) return TRUE;
    wchar_t text[512] = {};
    // GetWindowTextW never waits for another program's window, so a hanging one can't hang the game
    GetWindowTextW(h, text, 512);
    w.title = narrow(text);
    w.app = app_of(pid);
    l.out->push_back(std::move(w));
    return TRUE;
}

}  // namespace

const char* name() { return "windows"; }
Backend backend() {
#ifdef GSC_TEST_BUILD  // never in the library of the repo: tools/windows/gsc_build.ps1 -Test
    if (GetEnvironmentVariableW(L"GSC_TEST_DUPLICATION", nullptr, 0)) return Backend::DesktopDuplication;
#endif
    if (wgc_works()) return Backend::GraphicsCapture;
    if (duplication_works()) return Backend::DesktopDuplication;
    fail(Error::NotSupported, "this version of Windows can't capture the screen (Windows 8.1 or newer is needed)");
    return Backend::None;
}
bool supports(Feature f) {
    const Backend b = backend();
    if (b == Backend::None) return false;
    const bool wgc = b == Backend::GraphicsCapture;
    switch (f) {
        case Feature::Monitors: return true;
        case Feature::PointerChoice:
            if (!wgc || wgc_pointer_choice()) return true;
            break;
        default:
            if (wgc) return true;
    }
    fail(Error::NotSupported, f == Feature::PointerChoice ? "the mouse pointer can only be left out on Windows 10 version 2004 and newer" : "this needs Windows 10 version 1903 or newer");
    return false;
}
Permission permission() { return Permission::NotNeeded; }
Permission request_permission() { return Permission::NotNeeded; }

int monitors(std::vector<Monitor>& out) {
    for (const auto& s : screens()) {
        Monitor m{};
        m.id = (double)(UINT_PTR)s.id;
        m.name = narrow(s.device.substr(0, 4) == L"\\\\.\\" ? s.device.substr(4) : s.device);
        paths([&](const DISPLAYCONFIG_PATH_INFO& p, const std::wstring& dev) {
            if (dev != s.device) return;
            DISPLAYCONFIG_TARGET_DEVICE_NAME t{};
            t.header.type = DISPLAYCONFIG_DEVICE_INFO_GET_TARGET_NAME;
            t.header.size = sizeof(t);
            t.header.adapterId = p.targetInfo.adapterId;
            t.header.id = p.targetInfo.id;
            if (DisplayConfigGetDeviceInfo(&t.header) == ERROR_SUCCESS && t.monitorFriendlyDeviceName[0]) m.name = narrow(t.monitorFriendlyDeviceName);
            const auto& r = p.targetInfo.refreshRate;
            if (r.Denominator) m.refresh_rate = (double)r.Numerator / r.Denominator;
        });
        // a game that isn't aware of the screen's scale sees a smaller desktop: the picture still has every pixel
        DEVMODEW mode{};
        mode.dmSize = sizeof(mode);
        const int seen = s.rect.right - s.rect.left;
        m.scale = 1;
        if (seen > 0 && EnumDisplaySettingsW(s.device.c_str(), ENUM_CURRENT_SETTINGS, &mode)) m.scale = std::round((double)mode.dmPelsWidth / seen * 100) / 100;
        m.x = s.rect.left;
        m.y = s.rect.top;
        m.width = seen;
        m.height = s.rect.bottom - s.rect.top;
        m.is_primary = s.primary;
        m.is_hdr = hdr_on(s.id);
        out.push_back(std::move(m));
    }
    return 0;
}
int windows(bool with_own, std::vector<Window>& out) {
    Listing l{&out, with_own};
    EnumWindows(list_proc, (LPARAM)&l);
    return 0;
}

int start_monitor(double id, const Options& o, const FeedPtr& feed, SourcePtr& out) {
    for (const auto& s : screens()) {
        if ((double)(UINT_PTR)s.id != id) continue;
        feed->name(narrow(s.device.size() > 4 ? s.device.substr(4) : s.device), Kind::Monitor);
        if (backend() == Backend::DesktopDuplication) return duplication_start(s, o, feed, out);
        Target t;
        t.monitor = s.id;
        return wgc_start(t, o, feed, out);
    }
    return fail(Error::NotFound);
}
int start_window(double id, const Options& o, const FeedPtr& feed, SourcePtr& out) {
    if (!(id > 0 && id < 9e15)) return fail(Error::NotFound);
    Target t;
    t.window = reinterpret_cast<HWND>((UINT_PTR)id);
    if (!IsWindow(t.window)) return fail(Error::NotFound);
    wchar_t text[512] = {};
    GetWindowTextW(t.window, text, 512);
    feed->name(narrow(text), Kind::Window);
    return wgc_start(t, o, feed, out);
}
int start_picker(int, const Options& o, const FeedPtr& feed, SourcePtr& out) {
    if (wgc_picker_open()) return fail(Error::Busy);
    // Windows only shows the picker over the window in front; otherwise it says "nothing was picked" at once
    DWORD pid = 0;
    GetWindowThreadProcessId(GetForegroundWindow(), &pid);
    if (pid != GetCurrentProcessId()) return fail(Error::Failed, "the picker only opens while the game's window is in front");
    Target t;
    t.picker = true;
    return wgc_start(t, o, feed, out);
}

int set_graphics(double device, double context) {
    // two pointers from os_get_info: ask them who they are before they are used
    if (!(device > 0) || !(context > 0)) return fail(Error::NoGraphics);
    auto* dev = reinterpret_cast<IUnknown*>((UINT_PTR)device);
    auto* ctx = reinterpret_cast<IUnknown*>((UINT_PTR)context);
    d3d::ComPtr<ID3D11Device> d;
    d3d::ComPtr<ID3D11DeviceContext> c;
    if (FAILED(dev->QueryInterface(IID_PPV_ARGS(&d))) || FAILED(ctx->QueryInterface(IID_PPV_ARGS(&c)))) return fail(Error::NoGraphics);
    return d3d::gfx().set(d.Get(), c.Get());
}
void shutdown() {}  // the graphics device stays known: the game may start another capture

}  // namespace gsc::plat
