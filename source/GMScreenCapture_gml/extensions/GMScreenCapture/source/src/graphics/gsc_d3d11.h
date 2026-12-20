// The game's Direct3D 11 device, and drawing one texture over a render target without disturbing GameMaker's state.
#pragma once

#include "gsc_core.h"

#include <d3d11.h>
#include <wrl/client.h>

namespace gsc::d3d
{
using Microsoft::WRL::ComPtr;

// Sets the last error: ("CreateTexture2D failed (0x80070057)")
int hr_fail(const char* what, HRESULT hr);

class Gfx
{
public:
    // Takes GameMaker's device and immediate context. Again with another device (it was re-created): starts over.
    int set(ID3D11Device* dev, ID3D11DeviceContext* ctx);
    bool ready() const { return dev_ != nullptr; }
    ID3D11Device* dev() const { return dev_.Get(); }
    ID3D11DeviceContext* ctx() const { return ctx_.Get(); }
    unsigned generation() const { return gen_; }  // changes with the device: textures of an older one are useless

    // Draws a part of `src` (in pixels) over the whole of the current render target. white: see gsc_blit.hlsl
    int blit(ID3D11Texture2D* src, const Rect& part, float white);
    // Fills `tex` (made when needed) from rows of `pitch` bytes
    int upload(ComPtr<ID3D11Texture2D>& tex, DXGI_FORMAT fmt, int w, int h, const void* data, unsigned pitch);
    void reset();

private:
    ComPtr<ID3D11Device> dev_;
    ComPtr<ID3D11DeviceContext> ctx_;
    ComPtr<ID3D11VertexShader> vs_;
    ComPtr<ID3D11PixelShader> ps_;
    ComPtr<ID3D11Buffer> cb_;
    ComPtr<ID3D11SamplerState> point_, linear_;
    ComPtr<ID3D11RasterizerState> rs_;
    ComPtr<ID3D11BlendState> blend_;
    ComPtr<ID3D11DepthStencilState> depth_;
    unsigned gen_ = 0;
};
Gfx& gfx();
}  // namespace gsc::d3d
