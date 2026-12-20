// ##### extgen :: Auto-generated file do not edit!! #####

#pragma once
#include "core/GMExtUtils.h"

// Internal function used for fetching dispatched function calls to GML
GMEXPORT double __EXT_NATIVE__GMScreenCapture_invocation_handler(char* __ret_buffer, double __ret_buffer_length);

GMEXPORT char* __EXT_NATIVE__screen_capture_get_version();
GMEXPORT double __EXT_NATIVE__screen_capture_last_error_code();
GMEXPORT char* __EXT_NATIVE__screen_capture_last_error();
GMEXPORT double __EXT_NATIVE__screen_capture_is_supported();
GMEXPORT double __EXT_NATIVE__screen_capture_supports(double feature);
GMEXPORT double __EXT_NATIVE__screen_capture_get_backend();
GMEXPORT double __EXT_NATIVE__screen_capture_get_permission();
GMEXPORT double __EXT_NATIVE__screen_capture_request_permission();
GMEXPORT double __EXT_NATIVE__screen_capture_get_monitors(char* __ret_buffer, double __ret_buffer_length);
GMEXPORT double __EXT_NATIVE__screen_capture_get_windows(double with_own, char* __ret_buffer, double __ret_buffer_length);
GMEXPORT double __EXT_NATIVE__screen_capture_start_monitor(char* __arg_buffer, double __arg_buffer_length);
GMEXPORT double __EXT_NATIVE__screen_capture_start_window(char* __arg_buffer, double __arg_buffer_length);
GMEXPORT double __EXT_NATIVE__screen_capture_start_picker(char* __arg_buffer, double __arg_buffer_length);
GMEXPORT double __EXT_NATIVE__screen_capture_stop(double capture);
GMEXPORT double __EXT_NATIVE__screen_capture_shutdown();
GMEXPORT double __EXT_NATIVE__screen_capture_get_state(double capture);
GMEXPORT double __EXT_NATIVE__screen_capture_get_width(double capture);
GMEXPORT double __EXT_NATIVE__screen_capture_get_height(double capture);
GMEXPORT double __EXT_NATIVE__screen_capture_get_info(double capture, char* __ret_buffer, double __ret_buffer_length);
GMEXPORT double __EXT_NATIVE__screen_capture_set_region(double capture, double x, double y, double width, double height);
GMEXPORT double __EXT_NATIVE__screen_capture_set_max_fps(double capture, double max_fps);
GMEXPORT double __EXT_NATIVE__screen_capture_set_pointer(double capture, double visible);
GMEXPORT double __EXT_NATIVE____screen_capture_set_graphics(double device, double context);
GMEXPORT double __EXT_NATIVE____screen_capture_poll(double capture, double again);
GMEXPORT double __EXT_NATIVE____screen_capture_is_hdr(double capture);
GMEXPORT double __EXT_NATIVE____screen_capture_draw_target(double capture, double mode);

