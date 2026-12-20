// ##### extgen :: Auto-generated file do not edit!! #####

#pragma once
#include <cstdint>
#include <string_view>
#include <vector>
#include <array>
#include <optional>
#include "core/GMExtWire.h"

namespace gm_consts
{
}


namespace gm_enums
{
    enum class ScreenCaptureError : std::int32_t
    {
        Ok = 0,
        NotSupported = -1,
        InvalidArgument = -2,
        InvalidHandle = -3,
        PermissionNeeded = -4,
        Cancelled = -5,
        NotFound = -6,
        Busy = -7,
        NeedsClick = -8,
        NoGraphics = -9,
        NoPicture = -10,
        Failed = -11
    };

    enum class ScreenCaptureKind : std::int32_t
    {
        Unknown = 0,
        Monitor = 1,
        Window = 2,
        Tab = 4
    };

    enum class ScreenCaptureState : std::int32_t
    {
        Closed = 0,
        Starting = 1,
        Running = 2,
        Minimised = 3,
        Ended = 4
    };

    enum class ScreenCaptureEventType : std::int32_t
    {
        Started = 0,
        Resized = 1,
        Minimised = 2,
        Restored = 3,
        Ended = 4,
        Failed = 5
    };

    enum class ScreenCaptureBackend : std::int32_t
    {
        None = 0,
        GraphicsCapture = 1,
        DesktopDuplication = 2,
        ScreenCaptureKit = 3,
        X11 = 4,
        Portal = 5,
        Browser = 6
    };

    enum class ScreenCaptureFeature : std::int32_t
    {
        Monitors = 0,
        Windows = 1,
        Picker = 2,
        PointerChoice = 3,
        Hdr = 4,
        WindowState = 5
    };

    enum class ScreenCapturePermission : std::int32_t
    {
        NotNeeded = 0,
        Granted = 1,
        Missing = 2,
        AsksEachTime = 3,
        NotSupported = 4
    };

}


namespace gm_structs
{
    struct ScreenCaptureMonitor;
    struct ScreenCaptureWindow;
    struct ScreenCaptureOptions;
    struct ScreenCaptureEvent;
    struct ScreenCaptureInfo;
    struct ScreenCaptureMonitorList;
    struct ScreenCaptureWindowList;

    struct ScreenCaptureMonitor
    {
        double id;
        std::string name;
        std::int32_t x;
        std::int32_t y;
        std::int32_t width;
        std::int32_t height;
        double scale;
        double refresh_rate;
        bool is_primary;
        bool is_hdr;
    };

    struct ScreenCaptureWindow
    {
        double id;
        std::string title;
        std::string app;
        std::int32_t x;
        std::int32_t y;
        std::int32_t width;
        std::int32_t height;
        bool is_minimised;
        bool is_own;
    };

    struct ScreenCaptureOptions
    {
        std::optional<double> max_fps;
        std::optional<bool> pointer;
        std::optional<std::int32_t> region_x;
        std::optional<std::int32_t> region_y;
        std::optional<std::int32_t> region_width;
        std::optional<std::int32_t> region_height;
        std::optional<bool> hdr;
    };

    struct ScreenCaptureEvent
    {
        gm_enums::ScreenCaptureEventType type;
        std::int32_t capture;
        std::int32_t error;
        std::string message;
        std::int32_t width;
        std::int32_t height;
    };

    struct ScreenCaptureInfo
    {
        std::int32_t error;
        gm_enums::ScreenCaptureState state;
        gm_enums::ScreenCaptureKind kind;
        std::string name;
        std::int32_t source_width;
        std::int32_t source_height;
        std::int32_t x;
        std::int32_t y;
        std::int32_t width;
        std::int32_t height;
        bool is_hdr;
        double pictures;
        double shown;
        double skipped;
        double fps;
        double game_ms;
        double thread_ms;
        bool is_gpu;
    };

    struct ScreenCaptureMonitorList
    {
        std::int32_t error;
        std::int32_t count;
        std::vector<gm_structs::ScreenCaptureMonitor> monitors;
    };

    struct ScreenCaptureWindowList
    {
        std::int32_t error;
        std::int32_t count;
        std::vector<gm_structs::ScreenCaptureWindow> windows;
    };

}

namespace gm::wire::codec
{
    template<>
    inline void writeValue<gm_structs::ScreenCaptureMonitor>(gm::byteio::IByteWriter& _buf, const gm_structs::ScreenCaptureMonitor& obj)
    {
        gm::wire::codec::writeValue(_buf, obj.id);
        gm::wire::codec::writeValue(_buf, obj.name);
        gm::wire::codec::writeValue(_buf, obj.x);
        gm::wire::codec::writeValue(_buf, obj.y);
        gm::wire::codec::writeValue(_buf, obj.width);
        gm::wire::codec::writeValue(_buf, obj.height);
        gm::wire::codec::writeValue(_buf, obj.scale);
        gm::wire::codec::writeValue(_buf, obj.refresh_rate);
        gm::wire::codec::writeValue(_buf, obj.is_primary);
        gm::wire::codec::writeValue(_buf, obj.is_hdr);
    }

    template<>
    inline gm_structs::ScreenCaptureMonitor readValue<gm_structs::ScreenCaptureMonitor>(gm::byteio::BufferReader& _buf)
    {
        gm_structs::ScreenCaptureMonitor obj;
        obj.id = gm::wire::codec::readValue<double>(_buf);
        obj.name = gm::wire::codec::readValue<std::string>(_buf);
        obj.x = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.y = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.width = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.height = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.scale = gm::wire::codec::readValue<double>(_buf);
        obj.refresh_rate = gm::wire::codec::readValue<double>(_buf);
        obj.is_primary = gm::wire::codec::readValue<bool>(_buf);
        obj.is_hdr = gm::wire::codec::readValue<bool>(_buf);
        return obj;
    }

    template<>
    inline void writeValue<gm_structs::ScreenCaptureWindow>(gm::byteio::IByteWriter& _buf, const gm_structs::ScreenCaptureWindow& obj)
    {
        gm::wire::codec::writeValue(_buf, obj.id);
        gm::wire::codec::writeValue(_buf, obj.title);
        gm::wire::codec::writeValue(_buf, obj.app);
        gm::wire::codec::writeValue(_buf, obj.x);
        gm::wire::codec::writeValue(_buf, obj.y);
        gm::wire::codec::writeValue(_buf, obj.width);
        gm::wire::codec::writeValue(_buf, obj.height);
        gm::wire::codec::writeValue(_buf, obj.is_minimised);
        gm::wire::codec::writeValue(_buf, obj.is_own);
    }

    template<>
    inline gm_structs::ScreenCaptureWindow readValue<gm_structs::ScreenCaptureWindow>(gm::byteio::BufferReader& _buf)
    {
        gm_structs::ScreenCaptureWindow obj;
        obj.id = gm::wire::codec::readValue<double>(_buf);
        obj.title = gm::wire::codec::readValue<std::string>(_buf);
        obj.app = gm::wire::codec::readValue<std::string>(_buf);
        obj.x = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.y = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.width = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.height = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.is_minimised = gm::wire::codec::readValue<bool>(_buf);
        obj.is_own = gm::wire::codec::readValue<bool>(_buf);
        return obj;
    }

    template<>
    inline void writeValue<gm_structs::ScreenCaptureOptions>(gm::byteio::IByteWriter& _buf, const gm_structs::ScreenCaptureOptions& obj)
    {
        gm::wire::codec::writeValue(_buf, obj.max_fps);
        gm::wire::codec::writeValue(_buf, obj.pointer);
        gm::wire::codec::writeValue(_buf, obj.region_x);
        gm::wire::codec::writeValue(_buf, obj.region_y);
        gm::wire::codec::writeValue(_buf, obj.region_width);
        gm::wire::codec::writeValue(_buf, obj.region_height);
        gm::wire::codec::writeValue(_buf, obj.hdr);
    }

    template<>
    inline gm_structs::ScreenCaptureOptions readValue<gm_structs::ScreenCaptureOptions>(gm::byteio::BufferReader& _buf)
    {
        gm_structs::ScreenCaptureOptions obj;
        obj.max_fps = gm::wire::codec::readOptional<double>(_buf);
        obj.pointer = gm::wire::codec::readOptional<bool>(_buf);
        obj.region_x = gm::wire::codec::readOptional<std::int32_t>(_buf);
        obj.region_y = gm::wire::codec::readOptional<std::int32_t>(_buf);
        obj.region_width = gm::wire::codec::readOptional<std::int32_t>(_buf);
        obj.region_height = gm::wire::codec::readOptional<std::int32_t>(_buf);
        obj.hdr = gm::wire::codec::readOptional<bool>(_buf);
        return obj;
    }

    template<>
    inline void writeValue<gm_structs::ScreenCaptureEvent>(gm::byteio::IByteWriter& _buf, const gm_structs::ScreenCaptureEvent& obj)
    {
        gm::wire::codec::writeValue(_buf, obj.type);
        gm::wire::codec::writeValue(_buf, obj.capture);
        gm::wire::codec::writeValue(_buf, obj.error);
        gm::wire::codec::writeValue(_buf, obj.message);
        gm::wire::codec::writeValue(_buf, obj.width);
        gm::wire::codec::writeValue(_buf, obj.height);
    }

    template<>
    inline gm_structs::ScreenCaptureEvent readValue<gm_structs::ScreenCaptureEvent>(gm::byteio::BufferReader& _buf)
    {
        gm_structs::ScreenCaptureEvent obj;
        obj.type = gm::wire::codec::readValue<gm_enums::ScreenCaptureEventType>(_buf);
        obj.capture = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.error = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.message = gm::wire::codec::readValue<std::string>(_buf);
        obj.width = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.height = gm::wire::codec::readValue<std::int32_t>(_buf);
        return obj;
    }

    template<>
    inline void writeValue<gm_structs::ScreenCaptureInfo>(gm::byteio::IByteWriter& _buf, const gm_structs::ScreenCaptureInfo& obj)
    {
        gm::wire::codec::writeValue(_buf, obj.error);
        gm::wire::codec::writeValue(_buf, obj.state);
        gm::wire::codec::writeValue(_buf, obj.kind);
        gm::wire::codec::writeValue(_buf, obj.name);
        gm::wire::codec::writeValue(_buf, obj.source_width);
        gm::wire::codec::writeValue(_buf, obj.source_height);
        gm::wire::codec::writeValue(_buf, obj.x);
        gm::wire::codec::writeValue(_buf, obj.y);
        gm::wire::codec::writeValue(_buf, obj.width);
        gm::wire::codec::writeValue(_buf, obj.height);
        gm::wire::codec::writeValue(_buf, obj.is_hdr);
        gm::wire::codec::writeValue(_buf, obj.pictures);
        gm::wire::codec::writeValue(_buf, obj.shown);
        gm::wire::codec::writeValue(_buf, obj.skipped);
        gm::wire::codec::writeValue(_buf, obj.fps);
        gm::wire::codec::writeValue(_buf, obj.game_ms);
        gm::wire::codec::writeValue(_buf, obj.thread_ms);
        gm::wire::codec::writeValue(_buf, obj.is_gpu);
    }

    template<>
    inline gm_structs::ScreenCaptureInfo readValue<gm_structs::ScreenCaptureInfo>(gm::byteio::BufferReader& _buf)
    {
        gm_structs::ScreenCaptureInfo obj;
        obj.error = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.state = gm::wire::codec::readValue<gm_enums::ScreenCaptureState>(_buf);
        obj.kind = gm::wire::codec::readValue<gm_enums::ScreenCaptureKind>(_buf);
        obj.name = gm::wire::codec::readValue<std::string>(_buf);
        obj.source_width = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.source_height = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.x = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.y = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.width = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.height = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.is_hdr = gm::wire::codec::readValue<bool>(_buf);
        obj.pictures = gm::wire::codec::readValue<double>(_buf);
        obj.shown = gm::wire::codec::readValue<double>(_buf);
        obj.skipped = gm::wire::codec::readValue<double>(_buf);
        obj.fps = gm::wire::codec::readValue<double>(_buf);
        obj.game_ms = gm::wire::codec::readValue<double>(_buf);
        obj.thread_ms = gm::wire::codec::readValue<double>(_buf);
        obj.is_gpu = gm::wire::codec::readValue<bool>(_buf);
        return obj;
    }

    template<>
    inline void writeValue<gm_structs::ScreenCaptureMonitorList>(gm::byteio::IByteWriter& _buf, const gm_structs::ScreenCaptureMonitorList& obj)
    {
        gm::wire::codec::writeValue(_buf, obj.error);
        gm::wire::codec::writeValue(_buf, obj.count);
        gm::wire::codec::writeValue(_buf, obj.monitors);
    }

    template<>
    inline gm_structs::ScreenCaptureMonitorList readValue<gm_structs::ScreenCaptureMonitorList>(gm::byteio::BufferReader& _buf)
    {
        gm_structs::ScreenCaptureMonitorList obj;
        obj.error = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.count = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.monitors = gm::wire::codec::readVector<gm_structs::ScreenCaptureMonitor>(_buf);
        return obj;
    }

    template<>
    inline void writeValue<gm_structs::ScreenCaptureWindowList>(gm::byteio::IByteWriter& _buf, const gm_structs::ScreenCaptureWindowList& obj)
    {
        gm::wire::codec::writeValue(_buf, obj.error);
        gm::wire::codec::writeValue(_buf, obj.count);
        gm::wire::codec::writeValue(_buf, obj.windows);
    }

    template<>
    inline gm_structs::ScreenCaptureWindowList readValue<gm_structs::ScreenCaptureWindowList>(gm::byteio::BufferReader& _buf)
    {
        gm_structs::ScreenCaptureWindowList obj;
        obj.error = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.count = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.windows = gm::wire::codec::readVector<gm_structs::ScreenCaptureWindow>(_buf);
        return obj;
    }

}

namespace gm::wire::details
{
    template<>
    struct gm_struct_traits<gm_structs::ScreenCaptureMonitor>
    {
        static constexpr bool is_gm_struct = true;
        static constexpr std::uint32_t codec_id = 0;
    };

    template<>
    struct gm_struct_traits<gm_structs::ScreenCaptureWindow>
    {
        static constexpr bool is_gm_struct = true;
        static constexpr std::uint32_t codec_id = 1;
    };

    template<>
    struct gm_struct_traits<gm_structs::ScreenCaptureOptions>
    {
        static constexpr bool is_gm_struct = true;
        static constexpr std::uint32_t codec_id = 2;
    };

    template<>
    struct gm_struct_traits<gm_structs::ScreenCaptureEvent>
    {
        static constexpr bool is_gm_struct = true;
        static constexpr std::uint32_t codec_id = 3;
    };

    template<>
    struct gm_struct_traits<gm_structs::ScreenCaptureInfo>
    {
        static constexpr bool is_gm_struct = true;
        static constexpr std::uint32_t codec_id = 4;
    };

    template<>
    struct gm_struct_traits<gm_structs::ScreenCaptureMonitorList>
    {
        static constexpr bool is_gm_struct = true;
        static constexpr std::uint32_t codec_id = 5;
    };

    template<>
    struct gm_struct_traits<gm_structs::ScreenCaptureWindowList>
    {
        static constexpr bool is_gm_struct = true;
        static constexpr std::uint32_t codec_id = 6;
    };

}

std::string screen_capture_get_version();
std::int32_t screen_capture_last_error_code();
std::string screen_capture_last_error();
bool screen_capture_is_supported();
bool screen_capture_supports(std::int32_t feature);
std::int32_t screen_capture_get_backend();
std::int32_t screen_capture_get_permission();
std::int32_t screen_capture_request_permission();
gm_structs::ScreenCaptureMonitorList screen_capture_get_monitors();
gm_structs::ScreenCaptureWindowList screen_capture_get_windows(bool with_own);
std::int32_t screen_capture_start_monitor(double id, const std::optional<gm_structs::ScreenCaptureOptions>& options, const gm::wire::GMFunction& callback);
std::int32_t screen_capture_start_window(double id, const std::optional<gm_structs::ScreenCaptureOptions>& options, const gm::wire::GMFunction& callback);
std::int32_t screen_capture_start_picker(std::int32_t kinds, const std::optional<gm_structs::ScreenCaptureOptions>& options, const gm::wire::GMFunction& callback);
std::int32_t screen_capture_stop(std::int32_t capture);
void screen_capture_shutdown();
std::int32_t screen_capture_get_state(std::int32_t capture);
std::int32_t screen_capture_get_width(std::int32_t capture);
std::int32_t screen_capture_get_height(std::int32_t capture);
gm_structs::ScreenCaptureInfo screen_capture_get_info(std::int32_t capture);
std::int32_t screen_capture_set_region(std::int32_t capture, std::int32_t x, std::int32_t y, std::int32_t width, std::int32_t height);
std::int32_t screen_capture_set_max_fps(std::int32_t capture, double max_fps);
std::int32_t screen_capture_set_pointer(std::int32_t capture, bool visible);
std::int32_t __screen_capture_set_graphics(double device, double context);
std::int32_t __screen_capture_poll(std::int32_t capture, bool again);
std::int32_t __screen_capture_is_hdr(std::int32_t capture);
std::int32_t __screen_capture_draw_target(std::int32_t capture, std::int32_t mode);
