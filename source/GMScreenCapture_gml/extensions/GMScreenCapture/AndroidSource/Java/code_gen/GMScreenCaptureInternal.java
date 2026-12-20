package ${YYAndroidPackageName};
import static com.gamemaker.ExtensionCore.ExtBridge.GMScreenCaptureBridge.*;
import java.lang.String;
import java.nio.ByteBuffer;

public class GMScreenCaptureInternal extends RunnerSocial {
    public double __EXT_NATIVE__GMScreenCapture_invocation_handler(ByteBuffer __ret_buffer, double __ret_buffer_length)
    {
        return __EXT_JNI__GMScreenCapture_invocation_handler(__ret_buffer, __ret_buffer_length);
    }
    public String __EXT_NATIVE__screen_capture_get_version()
    {
        return __EXT_JNI__screen_capture_get_version();
    }
    public double __EXT_NATIVE__screen_capture_last_error_code()
    {
        return __EXT_JNI__screen_capture_last_error_code();
    }
    public String __EXT_NATIVE__screen_capture_last_error()
    {
        return __EXT_JNI__screen_capture_last_error();
    }
    public double __EXT_NATIVE__screen_capture_is_supported()
    {
        return __EXT_JNI__screen_capture_is_supported();
    }
    public double __EXT_NATIVE__screen_capture_supports(double feature)
    {
        return __EXT_JNI__screen_capture_supports(feature);
    }
    public double __EXT_NATIVE__screen_capture_get_backend()
    {
        return __EXT_JNI__screen_capture_get_backend();
    }
    public double __EXT_NATIVE__screen_capture_get_permission()
    {
        return __EXT_JNI__screen_capture_get_permission();
    }
    public double __EXT_NATIVE__screen_capture_request_permission()
    {
        return __EXT_JNI__screen_capture_request_permission();
    }
    public double __EXT_NATIVE__screen_capture_get_monitors(ByteBuffer __ret_buffer, double __ret_buffer_length)
    {
        return __EXT_JNI__screen_capture_get_monitors(__ret_buffer, __ret_buffer_length);
    }
    public double __EXT_NATIVE__screen_capture_get_windows(double with_own, ByteBuffer __ret_buffer, double __ret_buffer_length)
    {
        return __EXT_JNI__screen_capture_get_windows(with_own, __ret_buffer, __ret_buffer_length);
    }
    public double __EXT_NATIVE__screen_capture_start_monitor(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        return __EXT_JNI__screen_capture_start_monitor(__arg_buffer, __arg_buffer_length);
    }
    public double __EXT_NATIVE__screen_capture_start_window(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        return __EXT_JNI__screen_capture_start_window(__arg_buffer, __arg_buffer_length);
    }
    public double __EXT_NATIVE__screen_capture_start_picker(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        return __EXT_JNI__screen_capture_start_picker(__arg_buffer, __arg_buffer_length);
    }
    public double __EXT_NATIVE__screen_capture_stop(double capture)
    {
        return __EXT_JNI__screen_capture_stop(capture);
    }
    public double __EXT_NATIVE__screen_capture_shutdown()
    {
        return __EXT_JNI__screen_capture_shutdown();
    }
    public double __EXT_NATIVE__screen_capture_get_state(double capture)
    {
        return __EXT_JNI__screen_capture_get_state(capture);
    }
    public double __EXT_NATIVE__screen_capture_get_width(double capture)
    {
        return __EXT_JNI__screen_capture_get_width(capture);
    }
    public double __EXT_NATIVE__screen_capture_get_height(double capture)
    {
        return __EXT_JNI__screen_capture_get_height(capture);
    }
    public double __EXT_NATIVE__screen_capture_get_info(double capture, ByteBuffer __ret_buffer, double __ret_buffer_length)
    {
        return __EXT_JNI__screen_capture_get_info(capture, __ret_buffer, __ret_buffer_length);
    }
    public double __EXT_NATIVE__screen_capture_set_region(double capture, double x, double y, double width, double height)
    {
        return __EXT_JNI__screen_capture_set_region(capture, x, y, width, height);
    }
    public double __EXT_NATIVE__screen_capture_set_max_fps(double capture, double max_fps)
    {
        return __EXT_JNI__screen_capture_set_max_fps(capture, max_fps);
    }
    public double __EXT_NATIVE__screen_capture_set_pointer(double capture, double visible)
    {
        return __EXT_JNI__screen_capture_set_pointer(capture, visible);
    }
    public double __EXT_NATIVE____screen_capture_set_graphics(double device, double context)
    {
        return __EXT_JNI____screen_capture_set_graphics(device, context);
    }
    public double __EXT_NATIVE____screen_capture_poll(double capture, double again)
    {
        return __EXT_JNI____screen_capture_poll(capture, again);
    }
    public double __EXT_NATIVE____screen_capture_is_hdr(double capture)
    {
        return __EXT_JNI____screen_capture_is_hdr(capture);
    }
    public double __EXT_NATIVE____screen_capture_draw_target(double capture, double mode)
    {
        return __EXT_JNI____screen_capture_draw_target(capture, mode);
    }
}