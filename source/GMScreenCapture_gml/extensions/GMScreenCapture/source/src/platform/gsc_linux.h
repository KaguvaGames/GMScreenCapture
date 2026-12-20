// Linux: what the X11 part and the portal part share.
#pragma once

#include "gsc_core.h"
#include "graphics/gsc_gl.h"

namespace gsc::lin {

// A capture whose pictures come in memory: the newest one is loaded into a texture and drawn. Only the part the game shows is loaded
class MemorySource : public Source {
public:
    explicit MemorySource(std::shared_ptr<Mailbox> box) : box_(std::move(box)) {}
    ~MemorySource() override;
    uint64_t take(int& w, int& h) override;
    bool has(const Rect& part) const override;
    int draw(const Rect& part) override;

protected:
    std::shared_ptr<Mailbox> box_;
    const Picture* now_ = nullptr;
    gl::Tex tex_;
};

// The game's window, for the portal's dialog: "x11:1a0000b", or "" when there is none
std::string portal_parent();

// xdg-desktop-portal and PipeWire
bool portal_works();          // sets the last error when not
bool portal_pointer_choice();
bool portal_open();           // its dialog is open
int portal_start(int kinds, const Options& o, const FeedPtr& feed, SourcePtr& out);

}  // namespace gsc::lin
