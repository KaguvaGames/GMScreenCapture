// Windows: what the three files of the platform share.
#pragma once

#include "gsc_core.h"
#include "graphics/gsc_d3d11.h"

#include <windows.h>

namespace gsc::win {

struct Screen {
    HMONITOR id = nullptr;
    RECT rect{};
    std::wstring device;  // \\.\DISPLAY1 (the name Windows gives it)
    bool primary = false;
};
std::vector<Screen> screens();
bool hdr_on(HMONITOR m);
float white_of(HMONITOR m);  // the desktop's white in scRGB: 1 is 80 nits
HWND game_window();
std::string narrow(const std::wstring& w);

// Windows.Graphics.Capture. Any of the three targets
bool wgc_works();
bool wgc_pointer_choice();
struct Target {
    HMONITOR monitor = nullptr;
    HWND window = nullptr;
    bool picker = false;
};
int wgc_start(const Target& t, const Options& o, const FeedPtr& feed, SourcePtr& out);
bool wgc_picker_open();

// Desktop Duplication, for Windows 10 before version 1903 and Windows 8.1
bool duplication_works();
int duplication_start(const Screen& s, const Options& o, const FeedPtr& feed, SourcePtr& out);

}  // namespace gsc::win
