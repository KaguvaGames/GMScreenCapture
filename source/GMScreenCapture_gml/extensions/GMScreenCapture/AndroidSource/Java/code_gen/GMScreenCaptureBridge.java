package com.gamemaker.ExtensionCore.ExtBridge;
import java.lang.String;
import java.nio.ByteBuffer;
import ${YYAndroidPackageName}.GMExtUtils;

public final class GMScreenCaptureBridge {
    static {
        // this is the extension lib name
        System.loadLibrary("GMScreenCapture");
        nativeRegister();
    }
    // this registers the native functions on the C++ layer
    private static native void nativeRegister();

    public static String __EXT_JAVA__GetExtensionOption(String extName, String optName)
    {
        return GMExtUtils.GetExtensionOption(extName, optName);
    }

    public static native double __EXT_JNI__GMScreenCapture_invocation_handler(ByteBuffer __ret_buffer, double __ret_buffer_length);
    public static native String __EXT_JNI__screen_capture_get_version();
    public static native double __EXT_JNI__screen_capture_last_error_code();
    public static native String __EXT_JNI__screen_capture_last_error();
    public static native double __EXT_JNI__screen_capture_is_supported();
    public static native double __EXT_JNI__screen_capture_supports(double feature);
    public static native double __EXT_JNI__screen_capture_get_backend();
    public static native double __EXT_JNI__screen_capture_get_permission();
    public static native double __EXT_JNI__screen_capture_request_permission();
    public static native double __EXT_JNI__screen_capture_get_monitors(ByteBuffer __ret_buffer, double __ret_buffer_length);
    public static native double __EXT_JNI__screen_capture_get_windows(double with_own, ByteBuffer __ret_buffer, double __ret_buffer_length);
    public static native double __EXT_JNI__screen_capture_start_monitor(ByteBuffer __arg_buffer, double __arg_buffer_length);
    public static native double __EXT_JNI__screen_capture_start_window(ByteBuffer __arg_buffer, double __arg_buffer_length);
    public static native double __EXT_JNI__screen_capture_start_picker(ByteBuffer __arg_buffer, double __arg_buffer_length);
    public static native double __EXT_JNI__screen_capture_stop(double capture);
    public static native double __EXT_JNI__screen_capture_shutdown();
    public static native double __EXT_JNI__screen_capture_get_state(double capture);
    public static native double __EXT_JNI__screen_capture_get_width(double capture);
    public static native double __EXT_JNI__screen_capture_get_height(double capture);
    public static native double __EXT_JNI__screen_capture_get_info(double capture, ByteBuffer __ret_buffer, double __ret_buffer_length);
    public static native double __EXT_JNI__screen_capture_set_region(double capture, double x, double y, double width, double height);
    public static native double __EXT_JNI__screen_capture_set_max_fps(double capture, double max_fps);
    public static native double __EXT_JNI__screen_capture_set_pointer(double capture, double visible);
    public static native double __EXT_JNI____screen_capture_set_graphics(double device, double context);
    public static native double __EXT_JNI____screen_capture_poll(double capture, double again);
    public static native double __EXT_JNI____screen_capture_is_hdr(double capture);
    public static native double __EXT_JNI____screen_capture_draw_target(double capture, double mode);
}