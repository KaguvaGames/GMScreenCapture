/**
 * @function_partial screen_capture_get_version
 * @returns {String}
 * @function_end
 */

/**
 * @function_partial screen_capture_last_error_code
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial screen_capture_last_error
 * @returns {String}
 * @function_end
 */

/**
 * @function_partial screen_capture_is_supported
 * @returns {Bool}
 * @function_end
 */

/**
 * @function_partial screen_capture_supports
 * @param {Real} feature
 * @returns {Bool}
 * @function_end
 */

/**
 * @function_partial screen_capture_get_backend
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial screen_capture_get_permission
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial screen_capture_request_permission
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial screen_capture_get_monitors
 * @returns {Struct.ScreenCaptureMonitorList}
 * @function_end
 */

/**
 * @function_partial screen_capture_get_windows
 * @param {Bool} with_own
 * @returns {Struct.ScreenCaptureWindowList}
 * @function_end
 */

/**
 * @function_partial screen_capture_start_monitor
 * @param {Real} id
 * @param {Struct.ScreenCaptureOptions} [options]
 * @param {Function} callback
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial screen_capture_start_window
 * @param {Real} id
 * @param {Struct.ScreenCaptureOptions} [options]
 * @param {Function} callback
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial screen_capture_start_picker
 * @param {Real} kinds
 * @param {Struct.ScreenCaptureOptions} [options]
 * @param {Function} callback
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial screen_capture_stop
 * @param {Real} capture
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial screen_capture_shutdown
 * @function_end
 */

/**
 * @function_partial screen_capture_get_state
 * @param {Real} capture
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial screen_capture_get_width
 * @param {Real} capture
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial screen_capture_get_height
 * @param {Real} capture
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial screen_capture_get_info
 * @param {Real} capture
 * @returns {Struct.ScreenCaptureInfo}
 * @function_end
 */

/**
 * @function_partial screen_capture_set_region
 * @param {Real} capture
 * @param {Real} x
 * @param {Real} y
 * @param {Real} width
 * @param {Real} height
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial screen_capture_set_max_fps
 * @param {Real} capture
 * @param {Real} max_fps
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial screen_capture_set_pointer
 * @param {Real} capture
 * @param {Bool} visible
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial __screen_capture_set_graphics
 * @param {Real} device
 * @param {Real} context
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial __screen_capture_poll
 * @param {Real} capture
 * @param {Bool} again
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial __screen_capture_is_hdr
 * @param {Real} capture
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial __screen_capture_draw_target
 * @param {Real} capture
 * @param {Real} mode
 * @returns {Real}
 * @function_end
 */

/**
 * @struct_partial ScreenCaptureMonitor
 * @member {Real} id
 * @member {String} name
 * @member {Real} x
 * @member {Real} y
 * @member {Real} width
 * @member {Real} height
 * @member {Real} scale
 * @member {Real} refresh_rate
 * @member {Bool} is_primary
 * @member {Bool} is_hdr
 * @struct_end
 */

/**
 * @struct_partial ScreenCaptureWindow
 * @member {Real} id
 * @member {String} title
 * @member {String} app
 * @member {Real} x
 * @member {Real} y
 * @member {Real} width
 * @member {Real} height
 * @member {Bool} is_minimised
 * @member {Bool} is_own
 * @struct_end
 */

/**
 * @struct_partial ScreenCaptureOptions
 * @member {Real} [max_fps]
 * @member {Bool} [pointer]
 * @member {Real} [region_x]
 * @member {Real} [region_y]
 * @member {Real} [region_width]
 * @member {Real} [region_height]
 * @member {Bool} [hdr]
 * @struct_end
 */

/**
 * @struct_partial ScreenCaptureEvent
 * @member {Enum.ScreenCaptureEventType} type
 * @member {Real} capture
 * @member {Real} error
 * @member {String} message
 * @member {Real} width
 * @member {Real} height
 * @struct_end
 */

/**
 * @struct_partial ScreenCaptureInfo
 * @member {Real} error
 * @member {Enum.ScreenCaptureState} state
 * @member {Enum.ScreenCaptureKind} kind
 * @member {String} name
 * @member {Real} source_width
 * @member {Real} source_height
 * @member {Real} x
 * @member {Real} y
 * @member {Real} width
 * @member {Real} height
 * @member {Bool} is_hdr
 * @member {Real} pictures
 * @member {Real} shown
 * @member {Real} skipped
 * @member {Real} fps
 * @member {Real} game_ms
 * @member {Real} thread_ms
 * @member {Bool} is_gpu
 * @struct_end
 */

/**
 * @struct_partial ScreenCaptureMonitorList
 * @member {Real} error
 * @member {Real} count
 * @member {Array[Struct.ScreenCaptureMonitor]} monitors
 * @struct_end
 */

/**
 * @struct_partial ScreenCaptureWindowList
 * @member {Real} error
 * @member {Real} count
 * @member {Array[Struct.ScreenCaptureWindow]} windows
 * @struct_end
 */

/**
 * @enum_partial ScreenCaptureError
 * @member Ok
 * @member NotSupported
 * @member InvalidArgument
 * @member InvalidHandle
 * @member PermissionNeeded
 * @member Cancelled
 * @member NotFound
 * @member Busy
 * @member NeedsClick
 * @member NoGraphics
 * @member NoPicture
 * @member Failed
 * @enum_end
 */

/**
 * @enum_partial ScreenCaptureKind
 * @member Unknown
 * @member Monitor
 * @member Window
 * @member Tab
 * @enum_end
 */

/**
 * @enum_partial ScreenCaptureState
 * @member Closed
 * @member Starting
 * @member Running
 * @member Minimised
 * @member Ended
 * @enum_end
 */

/**
 * @enum_partial ScreenCaptureEventType
 * @member Started
 * @member Resized
 * @member Minimised
 * @member Restored
 * @member Ended
 * @member Failed
 * @enum_end
 */

/**
 * @enum_partial ScreenCaptureBackend
 * @member None
 * @member GraphicsCapture
 * @member DesktopDuplication
 * @member ScreenCaptureKit
 * @member X11
 * @member Portal
 * @member Browser
 * @enum_end
 */

/**
 * @enum_partial ScreenCaptureFeature
 * @member Monitors
 * @member Windows
 * @member Picker
 * @member PointerChoice
 * @member Hdr
 * @member WindowState
 * @enum_end
 */

/**
 * @enum_partial ScreenCapturePermission
 * @member NotNeeded
 * @member Granted
 * @member Missing
 * @member AsksEachTime
 * @member NotSupported
 * @enum_end
 */

