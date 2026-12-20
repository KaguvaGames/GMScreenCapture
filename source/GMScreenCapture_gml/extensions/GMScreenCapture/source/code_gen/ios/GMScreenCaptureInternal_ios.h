// ##### extgen :: Auto-generated file do not edit!! #####

#import <Foundation/Foundation.h>

@interface GMScreenCaptureInternal : NSObject
- (char*)__EXT_NATIVE__screen_capture_get_version;
- (double)__EXT_NATIVE__screen_capture_last_error_code;
- (char*)__EXT_NATIVE__screen_capture_last_error;
- (double)__EXT_NATIVE__screen_capture_is_supported;
- (double)__EXT_NATIVE__screen_capture_supports:(double)feature;
- (double)__EXT_NATIVE__screen_capture_get_backend;
- (double)__EXT_NATIVE__screen_capture_get_permission;
- (double)__EXT_NATIVE__screen_capture_request_permission;
- (double)__EXT_NATIVE__screen_capture_get_monitors:(char*)__ret_buffer arg1:(double)__ret_buffer_length;
- (double)__EXT_NATIVE__screen_capture_get_windows:(double)with_own arg1:(char*)__ret_buffer arg2:(double)__ret_buffer_length;
- (double)__EXT_NATIVE__screen_capture_start_monitor:(char*)__arg_buffer arg1:(double)__arg_buffer_length;
- (double)__EXT_NATIVE__screen_capture_start_window:(char*)__arg_buffer arg1:(double)__arg_buffer_length;
- (double)__EXT_NATIVE__screen_capture_start_picker:(char*)__arg_buffer arg1:(double)__arg_buffer_length;
- (double)__EXT_NATIVE__screen_capture_stop:(double)capture;
- (double)__EXT_NATIVE__screen_capture_shutdown;
- (double)__EXT_NATIVE__screen_capture_get_state:(double)capture;
- (double)__EXT_NATIVE__screen_capture_get_width:(double)capture;
- (double)__EXT_NATIVE__screen_capture_get_height:(double)capture;
- (double)__EXT_NATIVE__screen_capture_get_info:(double)capture arg1:(char*)__ret_buffer arg2:(double)__ret_buffer_length;
- (double)__EXT_NATIVE__screen_capture_set_region:(double)capture arg1:(double)x arg2:(double)y arg3:(double)width arg4:(double)height;
- (double)__EXT_NATIVE__screen_capture_set_max_fps:(double)capture arg1:(double)max_fps;
- (double)__EXT_NATIVE__screen_capture_set_pointer:(double)capture arg1:(double)visible;
- (double)__EXT_NATIVE____screen_capture_set_graphics:(double)device arg1:(double)context;
- (double)__EXT_NATIVE____screen_capture_poll:(double)capture arg1:(double)again;
- (double)__EXT_NATIVE____screen_capture_is_hdr:(double)capture;
- (double)__EXT_NATIVE____screen_capture_draw_target:(double)capture arg1:(double)mode;
- (double)__EXT_NATIVE__GMScreenCapture_invocation_handler:(char*)__ret_buffer arg1:(double)__ret_buffer_length;
@end

