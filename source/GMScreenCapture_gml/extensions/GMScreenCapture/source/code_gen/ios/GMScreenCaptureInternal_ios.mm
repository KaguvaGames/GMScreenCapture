// ##### extgen :: Auto-generated file do not edit!! #####

#import "GMScreenCaptureInternal_ios.h"
#import "native/GMScreenCaptureInternal_exports.h"
#import <objc/runtime.h>


extern "C" const char* extOptGetString(char* _ext, char* _opt);

// Adapter: matches const signature expected by the C++ API
static const char* ExtOptGetString(const char* ext, const char* opt)
{
    return extOptGetString(const_cast<char*>(ext), const_cast<char*>(opt));
}

static BOOL GMIsSubclassOf(Class cls, Class base)
{
    for (Class c = cls; c != Nil; c = class_getSuperclass(c)) {
        if (c == base) return YES;
    }
    return NO;
}

static void GMInjectSelectorsIntoSubclass(Class subclass, Class base)
{
    // Build set of methods already defined on subclass
    unsigned subCount = 0;
    Method *subList = class_copyMethodList(subclass, &subCount);

    CFMutableSetRef owned = CFSetCreateMutable(kCFAllocatorDefault, 0, NULL);
    for (unsigned i = 0; i < subCount; ++i) {
        CFSetAddValue(owned, method_getName(subList[i]));
    }

    // Walk base class methods
    unsigned baseCount = 0;
    Method *baseList = class_copyMethodList(base, &baseCount);

    for (unsigned i = 0; i < baseCount; ++i) {
        SEL sel = method_getName(baseList[i]);
        const char *name = sel_getName(sel);

        // Only inject extension selectors (methods prefixed with __EXT_NATIVE__)
        if (!name || strncmp(name, "__EXT_NATIVE__", 13) != 0) continue;

        // Add only if subclass doesn't already have it
        if (!CFSetContainsValue(owned, sel)) {
            IMP imp = method_getImplementation(baseList[i]);
            const char *types = method_getTypeEncoding(baseList[i]);
            if (class_addMethod(subclass, sel, imp, types)) {
                CFSetAddValue(owned, sel);
            }
        }
    }

    if (subList) free(subList);
    if (baseList) free(baseList);
    if (owned) CFRelease(owned);
}

@implementation GMScreenCaptureInternal

+ (void)load
{
    // Find all loaded classes
    int num = objc_getClassList(NULL, 0);
    if (num <= 0) return;

    Class *classes = (Class *)malloc(sizeof(Class) * (unsigned)num);
    num = objc_getClassList(classes, num);

    Class base = [GMScreenCaptureInternal class];

    for (int i = 0; i < num; ++i) {
        Class cls = classes[i];
        if (cls == base) continue;

        // We only care about direct or indirect subclasses
        if (GMIsSubclassOf(cls, base)) {
            GMInjectSelectorsIntoSubclass(cls, base);
        }
    }

    free(classes);

    gm::details::GMRTRunnerInterface ri{};
    ri.ExtOptGetString = &ExtOptGetString;
    GMExtensionInitialise(&ri, sizeof(ri));
}

- (char*)__EXT_NATIVE__screen_capture_get_version
{
    return __EXT_NATIVE__screen_capture_get_version();
}
- (double)__EXT_NATIVE__screen_capture_last_error_code
{
    return __EXT_NATIVE__screen_capture_last_error_code();
}
- (char*)__EXT_NATIVE__screen_capture_last_error
{
    return __EXT_NATIVE__screen_capture_last_error();
}
- (double)__EXT_NATIVE__screen_capture_is_supported
{
    return __EXT_NATIVE__screen_capture_is_supported();
}
- (double)__EXT_NATIVE__screen_capture_supports:(double)feature
{
    return __EXT_NATIVE__screen_capture_supports(feature);
}
- (double)__EXT_NATIVE__screen_capture_get_backend
{
    return __EXT_NATIVE__screen_capture_get_backend();
}
- (double)__EXT_NATIVE__screen_capture_get_permission
{
    return __EXT_NATIVE__screen_capture_get_permission();
}
- (double)__EXT_NATIVE__screen_capture_request_permission
{
    return __EXT_NATIVE__screen_capture_request_permission();
}
- (double)__EXT_NATIVE__screen_capture_get_monitors:(char*)__ret_buffer arg1:(double)__ret_buffer_length
{
    return __EXT_NATIVE__screen_capture_get_monitors(__ret_buffer, __ret_buffer_length);
}
- (double)__EXT_NATIVE__screen_capture_get_windows:(double)with_own arg1:(char*)__ret_buffer arg2:(double)__ret_buffer_length
{
    return __EXT_NATIVE__screen_capture_get_windows(with_own, __ret_buffer, __ret_buffer_length);
}
- (double)__EXT_NATIVE__screen_capture_start_monitor:(char*)__arg_buffer arg1:(double)__arg_buffer_length
{
    return __EXT_NATIVE__screen_capture_start_monitor(__arg_buffer, __arg_buffer_length);
}
- (double)__EXT_NATIVE__screen_capture_start_window:(char*)__arg_buffer arg1:(double)__arg_buffer_length
{
    return __EXT_NATIVE__screen_capture_start_window(__arg_buffer, __arg_buffer_length);
}
- (double)__EXT_NATIVE__screen_capture_start_picker:(char*)__arg_buffer arg1:(double)__arg_buffer_length
{
    return __EXT_NATIVE__screen_capture_start_picker(__arg_buffer, __arg_buffer_length);
}
- (double)__EXT_NATIVE__screen_capture_stop:(double)capture
{
    return __EXT_NATIVE__screen_capture_stop(capture);
}
- (double)__EXT_NATIVE__screen_capture_shutdown
{
    return __EXT_NATIVE__screen_capture_shutdown();
}
- (double)__EXT_NATIVE__screen_capture_get_state:(double)capture
{
    return __EXT_NATIVE__screen_capture_get_state(capture);
}
- (double)__EXT_NATIVE__screen_capture_get_width:(double)capture
{
    return __EXT_NATIVE__screen_capture_get_width(capture);
}
- (double)__EXT_NATIVE__screen_capture_get_height:(double)capture
{
    return __EXT_NATIVE__screen_capture_get_height(capture);
}
- (double)__EXT_NATIVE__screen_capture_get_info:(double)capture arg1:(char*)__ret_buffer arg2:(double)__ret_buffer_length
{
    return __EXT_NATIVE__screen_capture_get_info(capture, __ret_buffer, __ret_buffer_length);
}
- (double)__EXT_NATIVE__screen_capture_set_region:(double)capture arg1:(double)x arg2:(double)y arg3:(double)width arg4:(double)height
{
    return __EXT_NATIVE__screen_capture_set_region(capture, x, y, width, height);
}
- (double)__EXT_NATIVE__screen_capture_set_max_fps:(double)capture arg1:(double)max_fps
{
    return __EXT_NATIVE__screen_capture_set_max_fps(capture, max_fps);
}
- (double)__EXT_NATIVE__screen_capture_set_pointer:(double)capture arg1:(double)visible
{
    return __EXT_NATIVE__screen_capture_set_pointer(capture, visible);
}
- (double)__EXT_NATIVE____screen_capture_set_graphics:(double)device arg1:(double)context
{
    return __EXT_NATIVE____screen_capture_set_graphics(device, context);
}
- (double)__EXT_NATIVE____screen_capture_poll:(double)capture arg1:(double)again
{
    return __EXT_NATIVE____screen_capture_poll(capture, again);
}
- (double)__EXT_NATIVE____screen_capture_is_hdr:(double)capture
{
    return __EXT_NATIVE____screen_capture_is_hdr(capture);
}
- (double)__EXT_NATIVE____screen_capture_draw_target:(double)capture arg1:(double)mode
{
    return __EXT_NATIVE____screen_capture_draw_target(capture, mode);
}
- (double)__EXT_NATIVE__GMScreenCapture_invocation_handler:(char*)__arg_buffer arg1:(double)__arg_buffer_length
{
    return __EXT_NATIVE__GMScreenCapture_invocation_handler(__arg_buffer, __arg_buffer_length);
}
@end

