// Windows.Graphics.Capture: the pictures are made on the game's own graphics card and device, and are drawn into the game's surface
// with one draw call. They never leave the card. The yellow border Windows draws around the captured thing is left alone.
#include "gsc_win.h"

#include <ctxtcall.h>
#include <inspectable.h>
#include <shobjidl_core.h>
#include <windows.graphics.capture.interop.h>
#include <windows.graphics.directx.direct3d11.interop.h>
#include <winrt/Windows.Foundation.h>
#include <winrt/Windows.Foundation.Metadata.h>
#include <winrt/Windows.Graphics.Capture.h>
#include <winrt/Windows.Graphics.DirectX.Direct3D11.h>

#include <chrono>
#include <future>
#include <thread>

namespace gsc::win {
namespace {

namespace cap = winrt::Windows::Graphics::Capture;
namespace dx = winrt::Windows::Graphics::DirectX;
using winrt::Windows::Foundation::Metadata::ApiInformation;
using d3d::ComPtr;

std::string told(const winrt::hresult_error& e) {
    char s[16];
    std::snprintf(s, sizeof s, " (0x%08X)", (unsigned)(int32_t)e.code());
    return narrow(std::wstring(e.message())) + s;
}

// Windows Runtime without changing how the game's thread was set up for COM
void enter() {
    static CO_MTA_USAGE_COOKIE cookie = [] {
        CO_MTA_USAGE_COOKIE c{};
        CoIncrementMTAUsage(&c);
        return c;
    }();
    (void)cookie;
}

std::atomic<bool> g_picking{false};
#ifdef GSC_TEST_BUILD
std::atomic<long long> g_arrived{0}, g_taken{0}, g_drained{0};  // for tests/lib_test.cpp: does Windows send fewer, or does the thread lose some?
#endif

constexpr const char* Refused = "Windows does not let this window be captured";
constexpr int Buffers = 3;  // one is shown, one waits, one is being drawn by Windows

// Runs f on the thread the picker was opened on: Windows tells another thread that it is done, and that one may not read the answer
template <class F>
HRESULT back_on(IContextCallback* home, F&& f) {
    ComCallData d{};
    d.pUserDefined = &f;
    return home->ContextCallback([](ComCallData* c) -> HRESULT {
        (*static_cast<std::remove_reference_t<F>*>(c->pUserDefined))();
        return S_OK;
    }, &d, IID_ICallbackWithNoReentrancyToApplicationSTA, 5, nullptr);
}

// One capture. Its own thread makes every object of Windows, takes the pictures and closes everything: Windows refuses some of these
// objects on any other thread than the one that made them. Windows' threads call in with a lock of Windows held, so they only leave a note here;
// and no call into Windows is made with one of these locks held, or the two could wait for each other for ever.
// With the picker the thread is an STA with a message loop: the picker wants one, and the thing it gives may only be used where it was opened.
class Shared : public std::enable_shared_from_this<Shared> {
public:
    FeedPtr feed;
    Options options;  // hdr never changes; pointer: the first choice
    HWND window = nullptr;
    HMONITOR monitor = nullptr;
    HWND owner = nullptr;  // the game's window, with the picker
    std::atomic<float> white{1.0f};
    std::string text;  // why it did not start; read after `started` tells

    // the newest picture, for the game's thread
    std::mutex m;
    cap::Direct3D11CaptureFrame frame{nullptr};
    uint64_t number = 0;
    winrt::Windows::Graphics::SizeInt32 frame_size{};

    void give(const cap::GraphicsCaptureItem& what) { note([&] { next_ = what; }); }
    void pointer(bool on) { note([&] { pointer_ = on ? 1 : 0; }); }
    void stop() { note([&] { stop_ = true; }); }

    ~Shared() { CloseHandle(wake_); }

    void run(std::promise<Error>& started) {
        const bool sta = owner && SUCCEEDED(CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED | COINIT_DISABLE_OLE1DDE));
        work(started);
        if (sta) CoUninitialize();
    }

private:
    void work(std::promise<Error>& started) {
        try {
            started.set_value(prepare());
        } catch (const winrt::hresult_error& e) {
            const bool refused = window && e.code() == E_INVALIDARG;  // some versions of Windows say it later
            text = refused ? Refused : "Windows.Graphics.Capture: " + told(e);
            shut();
            started.set_value(refused ? Error::NotFound : Error::Failed);
            return;
        }
        if (owner) pick();
        auto look = std::chrono::steady_clock::now();
        for (int n = 1;;) {
            cap::GraphicsCaptureItem what{nullptr};
            int pointer = -1;
            bool fresh = false;
            {
                wait(look);
                std::lock_guard<std::mutex> l(notes_);
                if (stop_) break;
                std::swap(what, next_);
                std::swap(pointer, pointer_);
                std::swap(fresh, fresh_);
            }
            try {
                if (pointer >= 0) options.pointer = pointer != 0;
                if (what) begin(what);
                else if (pointer >= 0 && session_) session_.IsCursorCaptureEnabled(options.pointer);
                if (fresh) take();
            } catch (const winrt::hresult_error& e) {
                feed->failed(Error::Failed, "Windows.Graphics.Capture: " + told(e));
            }
            if (std::chrono::steady_clock::now() < look) continue;
            look = std::chrono::steady_clock::now() + std::chrono::milliseconds(100);
            if (window && !feed->over()) {
                if (!IsWindow(window)) feed->ended("the window was closed");
                else {
                    feed->minimised(IsIconic(window) != FALSE);
                    again();
                }
            }
            if (n++ % 10 == 0) check_colours();
        }
        show(nullptr, {});
        shut();
    }

    // Until there is a note, or until `end`
    void wait(std::chrono::steady_clock::time_point end) {
        const auto left = std::chrono::ceil<std::chrono::milliseconds>(end - std::chrono::steady_clock::now()).count();
        const DWORD ms = left > 0 ? (DWORD)left : 0;
        if (!owner) {
            WaitForSingleObject(wake_, ms);
            return;
        }
        MsgWaitForMultipleObjectsEx(1, &wake_, ms, QS_ALLINPUT, MWMO_INPUTAVAILABLE);
        MSG msg;
        while (PeekMessageW(&msg, nullptr, 0, 0, PM_REMOVE)) DispatchMessageW(&msg);
    }

    template <class F>
    void note(F&& f) {
        {
            std::lock_guard<std::mutex> l(notes_);
            f();
        }
        SetEvent(wake_);
    }

    dx::DirectXPixelFormat format() const { return wide_ ? dx::DirectXPixelFormat::R16G16B16A16Float : dx::DirectXPixelFormat::B8G8R8A8UIntNormalized; }
    bool want_wide(HMONITOR on) const {
#ifdef GSC_TEST_BUILD
        if (GetEnvironmentVariableW(L"GSC_TEST_FLOAT", nullptr, 0)) return true;
#endif
        return options.hdr || (on && hdr_on(on));
    }
    float level() const {
#ifdef GSC_TEST_BUILD
        // forced 16-bit pictures of a screen without HDR: Windows 10 gives 2 for white there, whatever it says about the screen
        if (GetEnvironmentVariableW(L"GSC_TEST_FLOAT", nullptr, 0) && on() && !hdr_on(on())) return 2.0f;
#endif
        return on() ? white_of(on()) : 1.0f;
    }
    HMONITOR on() const { return window ? MonitorFromWindow(window, MONITOR_DEFAULTTONEAREST) : monitor; }

    void pick() {
        try {
            ComPtr<IContextCallback> home;
            winrt::check_hresult(CoGetObjectContext(IID_PPV_ARGS(&home)));
            cap::GraphicsCapturePicker picker;
            winrt::check_hresult(picker.as<IInitializeWithWindow>()->Initialize(owner));
            picker.PickSingleItemAsync().Completed([s = shared_from_this(), home](auto&& op, winrt::Windows::Foundation::AsyncStatus) {
                g_picking = false;
                try {
                    cap::GraphicsCaptureItem got{nullptr};
                    HRESULT why = S_OK;
                    std::string name;
                    winrt::check_hresult(back_on(home.Get(), [&] {
                        try {
                            got = op.GetResults();
                            if (got) name = narrow(std::wstring(got.DisplayName()));
                        } catch (const winrt::hresult_error& e) {
                            why = e.code();
                        }
                        if (!got) return;
                        s->feed->name(name, Kind::Unknown);
                        s->give(got);
                        got = nullptr;
                        name = "ok";
                    }));
                    winrt::check_hresult(why);
                    if (name.empty()) s->feed->failed(Error::Cancelled, "");
                } catch (const winrt::hresult_error& e) {
                    s->feed->failed(Error::Failed, "the picker: " + told(e));
                }
            });
        } catch (const winrt::hresult_error& e) {
            g_picking = false;
            feed->failed(Error::Failed, "the picker: " + told(e));
        }
    }

    LONG_PTR border() const { return GetWindowLongPtrW(window, GWL_STYLE) & (WS_CAPTION | WS_THICKFRAME); }
    // A window that gets or loses its title bar, as games do between full screen and windowed: Windows 10 goes on with pictures that
    // are shifted by the invisible border. A new capture gets it right
    void again() {
        if (!session_ || IsIconic(window) || border() == border_) return;
        try {
            shut();
            const Error e = prepare();
            if (e != Error::Ok) feed->failed(e, text);
        } catch (const winrt::hresult_error& e) {
            feed->failed(Error::Failed, "Windows.Graphics.Capture: " + told(e));
        }
    }

    Error prepare() {
        border_ = window ? border() : 0;
        ComPtr<IDXGIDevice> dxgi;
        winrt::check_hresult(ComPtr<ID3D11Device>(d3d::gfx().dev()).As(&dxgi));
        winrt::com_ptr<::IInspectable> made;
        winrt::check_hresult(CreateDirect3D11DeviceFromDXGIDevice(dxgi.Get(), made.put()));
        device_ = made.as<dx::Direct3D11::IDirect3DDevice>();
        if (!window && !monitor) return Error::Ok;  // the picker will give one
        auto make = winrt::get_activation_factory<cap::GraphicsCaptureItem, IGraphicsCaptureItemInterop>();
        cap::GraphicsCaptureItem item{nullptr};
        const auto id = winrt::guid_of<ABI::Windows::Graphics::Capture::IGraphicsCaptureItem>();
        const HRESULT hr = window ? make->CreateForWindow(window, id, winrt::put_abi(item)) : make->CreateForMonitor(monitor, id, winrt::put_abi(item));
        if (hr == E_INVALIDARG) {
            text = Refused;
            return Error::NotFound;
        }
        winrt::check_hresult(hr);
        begin(item);
        return Error::Ok;
    }

    void begin(const cap::GraphicsCaptureItem& what) {
        item_ = what;
        wide_ = want_wide(on());
        white = level();
        size_ = item_.Size();
        if (size_.Width < 1 || size_.Height < 1) size_ = {1, 1};
        pool_ = cap::Direct3D11CaptureFramePool::CreateFreeThreaded(device_, format(), Buffers, size_);
        session_ = pool_.CreateCaptureSession(item_);
        if (!options.pointer) session_.IsCursorCaptureEnabled(false);
        std::weak_ptr<Shared> weak = weak_from_this();
        arrived_ = pool_.FrameArrived([weak](auto&&, auto&&) {
            if (auto s = weak.lock()) {
#ifdef GSC_TEST_BUILD
                g_arrived++;
#endif
                s->note([&] { s->fresh_ = true; });
            }
        });
        gone_ = item_.Closed([weak](auto&&, auto&&) {
            if (auto s = weak.lock()) s->feed->ended("it was closed");
        });
        session_.StartCapture();
    }

    void show(const cap::Direct3D11CaptureFrame& f, winrt::Windows::Graphics::SizeInt32 size) {
        cap::Direct3D11CaptureFrame old = f;
        {
            std::lock_guard<std::mutex> l(m);
            std::swap(old, frame);
            frame_size = size;
            if (frame) number++;
        }
        if (old) old.Close();
    }

    void take() {
        const double t = now_ms();
        cap::Direct3D11CaptureFrame newest{nullptr};
        while (auto f = pool_ ? pool_.TryGetNextFrame() : nullptr) {
#ifdef GSC_TEST_BUILD
            g_taken++;
            if (newest) g_drained++;
#endif
            if (newest) newest.Close();
            newest = f;
        }
        if (!newest) return;
        if (window && !IsWindowVisible(window)) return newest.Close();  // the last one of a closing or hidden window is black
        const auto size = newest.ContentSize();
        if (size == size_) {
            show(newest, size);
            feed->spent(now_ms() - t);
            feed->picture(size.Width, size.Height);
            return;
        }
        // another size: new buffers; Windows sends the picture again
        newest.Close();
        if (size.Width < 1 || size.Height < 1) return;
        size_ = size;
        pool_.Recreate(device_, format(), Buffers, size_);
    }

    // The window moved to a screen with or without HDR, or HDR was switched
    void check_colours() {
        if (!on()) return;
        const bool want = want_wide(on());
        white = level();
        if (!pool_ || want == wide_ || feed->over()) return;
        wide_ = want;
        try {
            pool_.Recreate(device_, format(), Buffers, size_);
        } catch (const winrt::hresult_error& e) {
            feed->failed(Error::Failed, "Windows.Graphics.Capture: " + told(e));
        }
    }

    void shut() {
        try {
            if (pool_) pool_.FrameArrived(arrived_);
            if (item_) item_.Closed(gone_);
            if (session_) session_.Close();
            if (pool_) pool_.Close();
        } catch (const winrt::hresult_error&) {
        }
        session_ = nullptr;
        pool_ = nullptr;
        item_ = nullptr;
        device_ = nullptr;
    }

    // notes for the thread
    std::mutex notes_;
    const HANDLE wake_ = CreateEventW(nullptr, FALSE, FALSE, nullptr);
    bool stop_ = false, fresh_ = false;
    int pointer_ = -1;  // -1: no change
    cap::GraphicsCaptureItem next_{nullptr};

    // only the thread uses these
    dx::Direct3D11::IDirect3DDevice device_{nullptr};
    cap::GraphicsCaptureItem item_{nullptr};
    cap::Direct3D11CaptureFramePool pool_{nullptr};
    cap::GraphicsCaptureSession session_{nullptr};
    winrt::event_token arrived_{}, gone_{};
    winrt::Windows::Graphics::SizeInt32 size_{};  // of the pool's pictures
    LONG_PTR border_ = 0;                         // the window's style when the capture began
    bool wide_ = false;                           // they are 16-bit float
};

class Wgc : public Source {
public:
    explicit Wgc(std::shared_ptr<Shared> s) : s_(std::move(s)), t_([this] { s_->run(started_); }) {}
    Error started() { return started_.get_future().get(); }  // once
    ~Wgc() override {
        s_->stop();
        t_.join();
    }
    uint64_t take(int& w, int& h) override {
        std::lock_guard<std::mutex> l(s_->m);
        if (!s_->frame) return 0;
        w = s_->frame_size.Width;
        h = s_->frame_size.Height;
        return s_->number;
    }
    int draw(const Rect& part) override {
        std::lock_guard<std::mutex> l(s_->m);
        if (!s_->frame) return fail(Error::NoPicture);
        ComPtr<ID3D11Texture2D> tex;
        try {
            auto access = s_->frame.Surface().as<::Windows::Graphics::DirectX::Direct3D11::IDirect3DDxgiInterfaceAccess>();
            const HRESULT hr = access->GetInterface(IID_PPV_ARGS(&tex));
            if (FAILED(hr)) return d3d::hr_fail("GetInterface", hr);
        } catch (const winrt::hresult_error& e) {
            return fail(Error::Failed, told(e));
        }
        D3D11_TEXTURE2D_DESC d{};
        tex->GetDesc(&d);
        const Rect in = cut(part, {0, 0, s_->frame_size.Width, s_->frame_size.Height});
        if (in.empty()) return fail(Error::NoPicture);
        const bool wide = d.Format == DXGI_FORMAT_R16G16B16A16_FLOAT;
        return d3d::gfx().blit(tex.Get(), in, wide && !s_->options.hdr ? s_->white.load() : 0.0f);
    }
    bool gpu() const override { return true; }
    bool hdr() const override { return s_->options.hdr; }
    int set_pointer(bool on) override {
        if (!wgc_pointer_choice()) return fail(Error::NotSupported, "the mouse pointer can only be left out on Windows 10 version 2004 and newer");
        s_->pointer(on);
        return 0;
    }

private:
    std::shared_ptr<Shared> s_;
    std::promise<Error> started_;
    std::thread t_;  // last: it starts when everything above is ready
};

}  // namespace

#ifdef GSC_TEST_BUILD
extern "C" __declspec(dllexport) void gsc_test_counts(long long* out) {
    out[0] = g_arrived;
    out[1] = g_taken;
    out[2] = g_drained;
}
#endif

bool wgc_works() {
    static const bool yes = [] {
        enter();
        try {
            return ApiInformation::IsApiContractPresent(L"Windows.Foundation.UniversalApiContract", 8) && cap::GraphicsCaptureSession::IsSupported();
        } catch (const winrt::hresult_error&) {
            return false;
        }
    }();
    return yes;
}
bool wgc_pointer_choice() {
    static const bool yes = [] {
        enter();
        try {
            return ApiInformation::IsPropertyPresent(L"Windows.Graphics.Capture.GraphicsCaptureSession", L"IsCursorCaptureEnabled");
        } catch (const winrt::hresult_error&) {
            return false;
        }
    }();
    return yes;
}
bool wgc_picker_open() { return g_picking; }

int wgc_start(const Target& t, const Options& o, const FeedPtr& feed, SourcePtr& out) {
    if (!d3d::gfx().ready()) return fail(Error::NoGraphics);
    enter();
    auto s = std::make_shared<Shared>();
    s->feed = feed;
    s->options = o;
    s->window = t.window;
    s->monitor = t.monitor;
    if (t.picker) {
        s->owner = game_window();
        g_picking = true;
    }
    auto w = std::make_unique<Wgc>(s);
    const Error e = w->started();
    if (e != Error::Ok) {
        if (t.picker) g_picking = false;
        return fail(e, s->text);
    }
    out = std::move(w);
    return 0;
}

}  // namespace gsc::win
