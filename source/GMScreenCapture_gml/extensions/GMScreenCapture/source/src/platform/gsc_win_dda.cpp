// Desktop Duplication: monitors only, for Windows versions without Windows.Graphics.Capture. A thread of its own takes the pictures on
// the card the monitor hangs on, and hands them over in memory: the game may run on another card.
#include "gsc_win.h"

#include <dxgi1_2.h>

#include <algorithm>
#include <cstring>
#include <thread>

namespace gsc::win {
namespace {
using d3d::ComPtr;

ComPtr<IDXGIOutput1> output_of(const std::wstring& device, ComPtr<IDXGIAdapter1>& adapter) {
    ComPtr<IDXGIFactory1> factory;
    if (FAILED(CreateDXGIFactory1(IID_PPV_ARGS(&factory)))) return nullptr;
    for (UINT i = 0; factory->EnumAdapters1(i, &adapter) == S_OK; i++) {
        ComPtr<IDXGIOutput> o;
        for (UINT j = 0; adapter->EnumOutputs(j, &o) == S_OK; j++) {
            DXGI_OUTPUT_DESC d{};
            ComPtr<IDXGIOutput1> o1;
            if (SUCCEEDED(o->GetDesc(&d)) && device == d.DeviceName && SUCCEEDED(o.As(&o1))) return o1;
        }
    }
    return nullptr;
}

class Duplication : public Source {
public:
    Duplication(const Screen& s, const Options& o, FeedPtr feed) : screen_(s), feed_(std::move(feed)), pointer_(o.pointer), fps_(o.max_fps) {
        thread_ = std::thread([this] { run(); });
    }
    ~Duplication() override {
        stop_ = true;
        thread_.join();
    }
    uint64_t take(int& w, int& h) override {
        now_ = box_.read();
        if (!now_) return 0;
        w = now_->w;
        h = now_->h;
        return now_->number;
    }
    int draw(const Rect& part) override {
        if (!now_) return fail(Error::NoPicture);
        const uint8_t* from = now_->data + (size_t)part.y * now_->pitch + (size_t)part.x * 4;
        const int r = d3d::gfx().upload(tex_, DXGI_FORMAT_B8G8R8A8_UNORM, part.w, part.h, from, (unsigned)now_->pitch);
        return r ? r : d3d::gfx().blit(tex_.Get(), {0, 0, part.w, part.h}, 0.0f);
    }
    void set_max_fps(double f) override { fps_ = f; }
    int set_pointer(bool on) override {
        pointer_ = on;
        return 0;
    }

private:
    void run() {
        double last_good = now_ms();
        while (!stop_) {
            const HRESULT hr = session();
            if (stop_) return;
            // the screen changed its size, the player locked the PC, a game went full screen: try again
            if (SUCCEEDED(hr)) last_good = now_ms();
            else if (now_ms() - last_good > 10000) {
                char s[80];
                std::snprintf(s, sizeof s, "Desktop Duplication stopped (0x%08lX)", (unsigned long)hr);
                if (feed_->state() == State::Starting) feed_->failed(Error::Failed, s);
                else feed_->ended(s);
                return;
            }
            for (int i = 0; i < 10 && !stop_; i++) Sleep(25);
        }
    }

    // One session, until Windows ends it. S_OK: pictures came
    HRESULT session() {
        ComPtr<IDXGIAdapter1> adapter;
        ComPtr<IDXGIOutput1> output = output_of(screen_.device, adapter);
        if (!output) return DXGI_ERROR_NOT_FOUND;
        ComPtr<ID3D11Device> dev;
        ComPtr<ID3D11DeviceContext> ctx;
        HRESULT hr = D3D11CreateDevice(adapter.Get(), D3D_DRIVER_TYPE_UNKNOWN, nullptr, 0, nullptr, 0, D3D11_SDK_VERSION, &dev, nullptr, &ctx);
        if (FAILED(hr)) return hr;
        ComPtr<IDXGIOutputDuplication> dup;
        hr = output->DuplicateOutput(dev.Get(), &dup);
        if (FAILED(hr)) return hr;
        DXGI_OUTDUPL_DESC dd{};
        dup->GetDesc(&dd);
        ComPtr<ID3D11Texture2D> staging;
        bool any = false;
        while (!stop_) {
            DXGI_OUTDUPL_FRAME_INFO info{};
            ComPtr<IDXGIResource> res;
            hr = dup->AcquireNextFrame(100, &info, &res);
            if (hr == DXGI_ERROR_WAIT_TIMEOUT) continue;
            if (FAILED(hr)) return any ? S_OK : hr;
            const double t = now_ms();
            const bool moved = info.LastMouseUpdateTime.QuadPart != 0;
            if (moved) {
                show_ = info.PointerPosition.Visible != FALSE;
                at_ = info.PointerPosition.Position;
            }
            if (info.PointerShapeBufferSize) {
                shape_.resize(info.PointerShapeBufferSize);
                UINT need = 0;
                if (FAILED(dup->GetFramePointerShape((UINT)shape_.size(), shape_.data(), &need, &shape_info_))) shape_.clear();
            }
            const bool painted = info.LastPresentTime.QuadPart != 0;
            if (painted || !staging) {
                ComPtr<ID3D11Texture2D> tex;
                hr = res.As(&tex);
                if (FAILED(hr)) return hr;
                if (!staging) {
                    D3D11_TEXTURE2D_DESC d{};
                    tex->GetDesc(&d);
                    d.Usage = D3D11_USAGE_STAGING;
                    d.BindFlags = d.MiscFlags = 0;
                    d.CPUAccessFlags = D3D11_CPU_ACCESS_READ;
                    hr = dev->CreateTexture2D(&d, nullptr, &staging);
                    if (FAILED(hr)) return hr;
                }
                ctx->CopyResource(staging.Get(), tex.Get());
            }
            dup->ReleaseFrame();
            painted_ = painted_ || painted;
            // the very first pictures can be black until the desktop is painted once
            if (painted_ && (painted || (moved && pointer_))) {
                D3D11_MAPPED_SUBRESOURCE m{};
                hr = ctx->Map(staging.Get(), 0, D3D11_MAP_READ, 0, &m);
                if (FAILED(hr)) return hr;
                D3D11_TEXTURE2D_DESC d{};
                staging->GetDesc(&d);
                write(static_cast<const uint8_t*>(m.pData), (int)m.RowPitch, (int)d.Width, (int)d.Height, dd.Rotation);
                ctx->Unmap(staging.Get(), 0);
                any = true;
                feed_->spent(now_ms() - t);
            }
            const double f = fps_, rest = f > 0 ? 1000 / f - (now_ms() - t) - 1 : 0;
            for (const double until = now_ms() + rest; !stop_ && now_ms() < until;) Sleep((DWORD)std::clamp(until - now_ms(), 1.0, 50.0));
        }
        return S_OK;
    }

    // The desktop picture comes the way the panel is built (sw x sh): turn it upright
    void write(const uint8_t* s, int pitch, int sw, int sh, DXGI_MODE_ROTATION turn) {
        const bool side = turn == DXGI_MODE_ROTATION_ROTATE90 || turn == DXGI_MODE_ROTATION_ROTATE270;
        const int w = side ? sh : sw, h = side ? sw : sh;
        Picture& p = box_.write();
        p.w = w;
        p.h = h;
        p.area = {0, 0, w, h};
        p.pitch = w * 4;
        p.rgba = false;
        p.room((size_t)p.pitch * h);
        auto px = [&](int x, int y) { return s + (size_t)y * pitch + (size_t)x * 4; };
        for (int y = 0; y < h; y++) {
            auto* d = reinterpret_cast<uint32_t*>(p.data + (size_t)y * p.pitch);
            switch (turn) {
                case DXGI_MODE_ROTATION_ROTATE90:
                    for (int x = 0; x < w; x++) std::memcpy(d + x, px(y, w - 1 - x), 4);
                    break;
                case DXGI_MODE_ROTATION_ROTATE180:
                    for (int x = 0; x < w; x++) std::memcpy(d + x, px(w - 1 - x, h - 1 - y), 4);
                    break;
                case DXGI_MODE_ROTATION_ROTATE270:
                    for (int x = 0; x < w; x++) std::memcpy(d + x, px(h - 1 - y, x), 4);
                    break;
                default: std::memcpy(d, px(0, y), (size_t)w * 4);
            }
        }
        if (pointer_ && show_ && !shape_.empty()) draw_pointer(p);
        box_.publish();
        feed_->picture(w, h);
    }

    void draw_pointer(Picture& p) {
        const bool mono = shape_info_.Type == DXGI_OUTDUPL_POINTER_SHAPE_TYPE_MONOCHROME;
        const int w = (int)shape_info_.Width, h = (int)shape_info_.Height / (mono ? 2 : 1), pitch = (int)shape_info_.Pitch;
        if ((size_t)pitch * shape_info_.Height > shape_.size()) return;
        const bool masked = shape_info_.Type == DXGI_OUTDUPL_POINTER_SHAPE_TYPE_MASKED_COLOR;
        for (int y = 0; y < h; y++)
            for (int x = 0; x < w; x++) {
                const int tx = at_.x + x, ty = at_.y + y;
                if (tx < 0 || ty < 0 || tx >= p.w || ty >= p.h) continue;
                uint8_t* d = p.data + (size_t)ty * p.pitch + (size_t)tx * 4;
                if (mono) {
                    const uint8_t bit = (uint8_t)(0x80 >> (x & 7));
                    const bool keep = (shape_[(size_t)y * pitch + x / 8] & bit) != 0, flip = (shape_[(size_t)(y + h) * pitch + x / 8] & bit) != 0;
                    for (int k = 0; k < 3; k++) d[k] = (uint8_t)((keep ? d[k] : 0) ^ (flip ? 255 : 0));
                    continue;
                }
                const uint8_t* s = &shape_[(size_t)y * pitch + (size_t)x * 4];
                for (int k = 0; k < 3; k++) d[k] = masked ? (uint8_t)(s[3] ? d[k] ^ s[k] : s[k]) : (uint8_t)((s[k] * s[3] + d[k] * (255 - s[3]) + 127) / 255);
            }
    }

    Screen screen_;
    FeedPtr feed_;
    Mailbox box_;
    const Picture* now_ = nullptr;
    ComPtr<ID3D11Texture2D> tex_;
    std::atomic<bool> stop_{false}, pointer_;
    std::atomic<double> fps_;
    bool show_ = false, painted_ = false;
    POINT at_{};
    std::vector<uint8_t> shape_;
    DXGI_OUTDUPL_POINTER_SHAPE_INFO shape_info_{};
    std::thread thread_;
};

}  // namespace

bool duplication_works() {
    static const bool yes = [] {
        ComPtr<IDXGIFactory1> factory;
        ComPtr<IDXGIFactory2> newer;
        return SUCCEEDED(CreateDXGIFactory1(IID_PPV_ARGS(&factory))) && SUCCEEDED(factory.As(&newer));
    }();
    return yes;
}
int duplication_start(const Screen& s, const Options& o, const FeedPtr& feed, SourcePtr& out) {
    if (!d3d::gfx().ready()) return fail(Error::NoGraphics);
    out = std::make_unique<Duplication>(s, o, feed);
    return 0;
}

}  // namespace gsc::win
