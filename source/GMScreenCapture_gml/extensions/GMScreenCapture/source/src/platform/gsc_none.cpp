// Phones: the same functions, and every answer is NotSupported.
#include "gsc_core.h"

namespace gsc::plat {
const char* name() {
#if defined(__ANDROID__)
    return "android";
#else
    return "ios";
#endif
}
static int no() { return fail(Error::NotSupported); }
Backend backend() {
    no();
    return Backend::None;
}
bool supports(Feature) {
    no();
    return false;
}
Permission permission() { return Permission::NotSupported; }
Permission request_permission() { return Permission::NotSupported; }
int monitors(std::vector<Monitor>&) { return no(); }
int windows(bool, std::vector<Window>&) { return no(); }
int start_monitor(double, const Options&, const FeedPtr&, SourcePtr&) { return no(); }
int start_window(double, const Options&, const FeedPtr&, SourcePtr&) { return no(); }
int start_picker(int, const Options&, const FeedPtr&, SourcePtr&) { return no(); }
int set_graphics(double, double) { return no(); }
void shutdown() {}
}  // namespace gsc::plat
