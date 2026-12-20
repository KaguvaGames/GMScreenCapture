// ##### extgen :: Auto-generated file do not edit!! #####

#include "GMScreenCaptureInternal_native.h"
#include "GMScreenCaptureInternal_exports.h"

using namespace gm_structs;
using namespace gm::wire::codec;

static gm::runtime::DispatchQueue __dispatch_queue;

// Internal function used for fetching dispatched function calls to GML
GMEXPORT double __EXT_NATIVE__GMScreenCapture_invocation_handler(char* __ret_buffer, double __ret_buffer_length)
{
    gm::byteio::BufferWriter __bw{ __ret_buffer, static_cast<size_t>(__ret_buffer_length) };
    return __dispatch_queue.fetch(__bw);
}

GMEXPORT char* __EXT_NATIVE__screen_capture_get_version()
{
    static std::string __result;
    __result = screen_capture_get_version();
    return (char*)__result.c_str();
}

GMEXPORT double __EXT_NATIVE__screen_capture_last_error_code()
{
    auto&& __result = screen_capture_last_error_code();
    return static_cast<double>(__result);
}

GMEXPORT char* __EXT_NATIVE__screen_capture_last_error()
{
    static std::string __result;
    __result = screen_capture_last_error();
    return (char*)__result.c_str();
}

GMEXPORT double __EXT_NATIVE__screen_capture_is_supported()
{
    auto&& __result = screen_capture_is_supported();
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__screen_capture_supports(double feature)
{
    auto&& __result = screen_capture_supports(static_cast<std::int32_t>(feature));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__screen_capture_get_backend()
{
    auto&& __result = screen_capture_get_backend();
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__screen_capture_get_permission()
{
    auto&& __result = screen_capture_get_permission();
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__screen_capture_request_permission()
{
    auto&& __result = screen_capture_request_permission();
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__screen_capture_get_monitors(char* __ret_buffer, double __ret_buffer_length)
{
    auto&& __result = screen_capture_get_monitors();
    gm::byteio::BufferWriter __bw{__ret_buffer, static_cast<size_t>(__ret_buffer_length)};

    // return: __result, type: struct ScreenCaptureMonitorList
    gm::wire::codec::writeValue(__bw, __result);
    return 0;
}

GMEXPORT double __EXT_NATIVE__screen_capture_get_windows(double with_own, char* __ret_buffer, double __ret_buffer_length)
{
    auto&& __result = screen_capture_get_windows(static_cast<bool>(with_own));
    gm::byteio::BufferWriter __bw{__ret_buffer, static_cast<size_t>(__ret_buffer_length)};

    // return: __result, type: struct ScreenCaptureWindowList
    gm::wire::codec::writeValue(__bw, __result);
    return 0;
}

GMEXPORT double __EXT_NATIVE__screen_capture_start_monitor(char* __arg_buffer, double __arg_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: id, type: Float64
    double id = gm::wire::codec::readValue<double>(__br);

    // field: options, type: optional<struct ScreenCaptureOptions>
    std::optional<gm_structs::ScreenCaptureOptions> options = gm::wire::codec::readOptional<gm_structs::ScreenCaptureOptions>(__br);

    // field: callback, type: Function
    gm::wire::GMFunction callback = gm::wire::codec::readFunction(__br, &__dispatch_queue);

    auto&& __result = screen_capture_start_monitor(id, options, callback);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__screen_capture_start_window(char* __arg_buffer, double __arg_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: id, type: Float64
    double id = gm::wire::codec::readValue<double>(__br);

    // field: options, type: optional<struct ScreenCaptureOptions>
    std::optional<gm_structs::ScreenCaptureOptions> options = gm::wire::codec::readOptional<gm_structs::ScreenCaptureOptions>(__br);

    // field: callback, type: Function
    gm::wire::GMFunction callback = gm::wire::codec::readFunction(__br, &__dispatch_queue);

    auto&& __result = screen_capture_start_window(id, options, callback);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__screen_capture_start_picker(char* __arg_buffer, double __arg_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: kinds, type: Int32
    std::int32_t kinds = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: options, type: optional<struct ScreenCaptureOptions>
    std::optional<gm_structs::ScreenCaptureOptions> options = gm::wire::codec::readOptional<gm_structs::ScreenCaptureOptions>(__br);

    // field: callback, type: Function
    gm::wire::GMFunction callback = gm::wire::codec::readFunction(__br, &__dispatch_queue);

    auto&& __result = screen_capture_start_picker(kinds, options, callback);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__screen_capture_stop(double capture)
{
    auto&& __result = screen_capture_stop(static_cast<std::int32_t>(capture));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__screen_capture_shutdown()
{
    screen_capture_shutdown();
    return 0;
}

GMEXPORT double __EXT_NATIVE__screen_capture_get_state(double capture)
{
    auto&& __result = screen_capture_get_state(static_cast<std::int32_t>(capture));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__screen_capture_get_width(double capture)
{
    auto&& __result = screen_capture_get_width(static_cast<std::int32_t>(capture));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__screen_capture_get_height(double capture)
{
    auto&& __result = screen_capture_get_height(static_cast<std::int32_t>(capture));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__screen_capture_get_info(double capture, char* __ret_buffer, double __ret_buffer_length)
{
    auto&& __result = screen_capture_get_info(static_cast<std::int32_t>(capture));
    gm::byteio::BufferWriter __bw{__ret_buffer, static_cast<size_t>(__ret_buffer_length)};

    // return: __result, type: struct ScreenCaptureInfo
    gm::wire::codec::writeValue(__bw, __result);
    return 0;
}

GMEXPORT double __EXT_NATIVE__screen_capture_set_region(double capture, double x, double y, double width, double height)
{
    auto&& __result = screen_capture_set_region(static_cast<std::int32_t>(capture), static_cast<std::int32_t>(x), static_cast<std::int32_t>(y), static_cast<std::int32_t>(width), static_cast<std::int32_t>(height));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__screen_capture_set_max_fps(double capture, double max_fps)
{
    auto&& __result = screen_capture_set_max_fps(static_cast<std::int32_t>(capture), static_cast<double>(max_fps));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__screen_capture_set_pointer(double capture, double visible)
{
    auto&& __result = screen_capture_set_pointer(static_cast<std::int32_t>(capture), static_cast<bool>(visible));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE____screen_capture_set_graphics(double device, double context)
{
    auto&& __result = __screen_capture_set_graphics(static_cast<double>(device), static_cast<double>(context));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE____screen_capture_poll(double capture, double again)
{
    auto&& __result = __screen_capture_poll(static_cast<std::int32_t>(capture), static_cast<bool>(again));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE____screen_capture_is_hdr(double capture)
{
    auto&& __result = __screen_capture_is_hdr(static_cast<std::int32_t>(capture));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE____screen_capture_draw_target(double capture, double mode)
{
    auto&& __result = __screen_capture_draw_target(static_cast<std::int32_t>(capture), static_cast<std::int32_t>(mode));
    return static_cast<double>(__result);
}

