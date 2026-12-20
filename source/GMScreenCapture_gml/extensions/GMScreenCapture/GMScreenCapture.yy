{
  "$GMExtension": "",
  "%Name": "GMScreenCapture",
  "androidactivityinject": null,
  "androidclassname": "GMScreenCapture",
  "androidcodeinjection": "",
  "androidinject": null,
  "androidmanifestinject": null,
  "androidPermissions": [],
  "androidProps": true,
  "androidsourcedir": "",
  "author": "",
  "classname": "GMScreenCapture",
  "copyToTargets": -1,
  "description": "A monitor or another program's window, live, as a surface of the game",
  "exportToGame": true,
  "extensionVersion": "1.0.0",
  "files": [
    {
      "$GMExtensionFile": "v1",
      "%Name": "",
      "constants": [],
      "copyToTargets": -1,
      "filename": "GMScreenCapture.ext",
      "final": "screen_capture_shutdown",
      "functions": [
        {
          "$GMExtensionFunction": "",
          "%Name": "screen_capture_get_version",
          "argCount": 0,
          "args": [],
          "documentation": "@returns {String}",
          "externalName": "__EXT_NATIVE__screen_capture_get_version",
          "help": "",
          "hidden": false,
          "kind": 4,
          "name": "screen_capture_get_version",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 1
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "screen_capture_last_error_code",
          "argCount": 0,
          "args": [],
          "documentation": "@returns {Real}",
          "externalName": "__EXT_NATIVE__screen_capture_last_error_code",
          "help": "",
          "hidden": false,
          "kind": 4,
          "name": "screen_capture_last_error_code",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "screen_capture_last_error",
          "argCount": 0,
          "args": [],
          "documentation": "@returns {String}",
          "externalName": "__EXT_NATIVE__screen_capture_last_error",
          "help": "",
          "hidden": false,
          "kind": 4,
          "name": "screen_capture_last_error",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 1
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "screen_capture_is_supported",
          "argCount": 0,
          "args": [],
          "documentation": "@returns {Real}",
          "externalName": "__EXT_NATIVE__screen_capture_is_supported",
          "help": "",
          "hidden": false,
          "kind": 4,
          "name": "screen_capture_is_supported",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "screen_capture_supports",
          "argCount": 1,
          "args": [
            2
          ],
          "documentation": "@param {Real} feature\n@returns {Real}",
          "externalName": "__EXT_NATIVE__screen_capture_supports",
          "help": "",
          "hidden": false,
          "kind": 4,
          "name": "screen_capture_supports",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "screen_capture_get_backend",
          "argCount": 0,
          "args": [],
          "documentation": "@returns {Real}",
          "externalName": "__EXT_NATIVE__screen_capture_get_backend",
          "help": "",
          "hidden": false,
          "kind": 4,
          "name": "screen_capture_get_backend",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "screen_capture_get_permission",
          "argCount": 0,
          "args": [],
          "documentation": "@returns {Real}",
          "externalName": "__EXT_NATIVE__screen_capture_get_permission",
          "help": "",
          "hidden": false,
          "kind": 4,
          "name": "screen_capture_get_permission",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "screen_capture_request_permission",
          "argCount": 0,
          "args": [],
          "documentation": "@returns {Real}",
          "externalName": "__EXT_NATIVE__screen_capture_request_permission",
          "help": "",
          "hidden": false,
          "kind": 4,
          "name": "screen_capture_request_permission",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "__screen_capture_get_monitors",
          "argCount": 2,
          "args": [
            1,
            2
          ],
          "documentation": "@param {Pointer} _ret_buffer\n@param {Real} _ret_buffer_length\n@returns {Real}",
          "externalName": "__EXT_NATIVE__screen_capture_get_monitors",
          "help": "",
          "hidden": true,
          "kind": 4,
          "name": "__screen_capture_get_monitors",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "__screen_capture_get_windows",
          "argCount": 3,
          "args": [
            2,
            1,
            2
          ],
          "documentation": "@param {Real} with_own\n@param {Pointer} _ret_buffer\n@param {Real} _ret_buffer_length\n@returns {Real}",
          "externalName": "__EXT_NATIVE__screen_capture_get_windows",
          "help": "",
          "hidden": true,
          "kind": 4,
          "name": "__screen_capture_get_windows",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "__screen_capture_start_monitor",
          "argCount": 2,
          "args": [
            1,
            2
          ],
          "documentation": "@param {Pointer} _arg_buffer\n@param {Real} _arg_buffer_length\n@returns {Real}",
          "externalName": "__EXT_NATIVE__screen_capture_start_monitor",
          "help": "",
          "hidden": true,
          "kind": 4,
          "name": "__screen_capture_start_monitor",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "__screen_capture_start_window",
          "argCount": 2,
          "args": [
            1,
            2
          ],
          "documentation": "@param {Pointer} _arg_buffer\n@param {Real} _arg_buffer_length\n@returns {Real}",
          "externalName": "__EXT_NATIVE__screen_capture_start_window",
          "help": "",
          "hidden": true,
          "kind": 4,
          "name": "__screen_capture_start_window",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "__screen_capture_start_picker",
          "argCount": 2,
          "args": [
            1,
            2
          ],
          "documentation": "@param {Pointer} _arg_buffer\n@param {Real} _arg_buffer_length\n@returns {Real}",
          "externalName": "__EXT_NATIVE__screen_capture_start_picker",
          "help": "",
          "hidden": true,
          "kind": 4,
          "name": "__screen_capture_start_picker",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "screen_capture_stop",
          "argCount": 1,
          "args": [
            2
          ],
          "documentation": "@param {Real} capture\n@returns {Real}",
          "externalName": "__EXT_NATIVE__screen_capture_stop",
          "help": "",
          "hidden": false,
          "kind": 4,
          "name": "screen_capture_stop",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "screen_capture_shutdown",
          "argCount": 0,
          "args": [],
          "documentation": "@returns {Real}",
          "externalName": "__EXT_NATIVE__screen_capture_shutdown",
          "help": "",
          "hidden": false,
          "kind": 4,
          "name": "screen_capture_shutdown",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "screen_capture_get_state",
          "argCount": 1,
          "args": [
            2
          ],
          "documentation": "@param {Real} capture\n@returns {Real}",
          "externalName": "__EXT_NATIVE__screen_capture_get_state",
          "help": "",
          "hidden": false,
          "kind": 4,
          "name": "screen_capture_get_state",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "screen_capture_get_width",
          "argCount": 1,
          "args": [
            2
          ],
          "documentation": "@param {Real} capture\n@returns {Real}",
          "externalName": "__EXT_NATIVE__screen_capture_get_width",
          "help": "",
          "hidden": false,
          "kind": 4,
          "name": "screen_capture_get_width",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "screen_capture_get_height",
          "argCount": 1,
          "args": [
            2
          ],
          "documentation": "@param {Real} capture\n@returns {Real}",
          "externalName": "__EXT_NATIVE__screen_capture_get_height",
          "help": "",
          "hidden": false,
          "kind": 4,
          "name": "screen_capture_get_height",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "__screen_capture_get_info",
          "argCount": 3,
          "args": [
            2,
            1,
            2
          ],
          "documentation": "@param {Real} capture\n@param {Pointer} _ret_buffer\n@param {Real} _ret_buffer_length\n@returns {Real}",
          "externalName": "__EXT_NATIVE__screen_capture_get_info",
          "help": "",
          "hidden": true,
          "kind": 4,
          "name": "__screen_capture_get_info",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "screen_capture_set_region",
          "argCount": 5,
          "args": [
            2,
            2,
            2,
            2,
            2
          ],
          "documentation": "@param {Real} capture\n@param {Real} x\n@param {Real} y\n@param {Real} width\n@param {Real} height\n@returns {Real}",
          "externalName": "__EXT_NATIVE__screen_capture_set_region",
          "help": "",
          "hidden": false,
          "kind": 4,
          "name": "screen_capture_set_region",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "screen_capture_set_max_fps",
          "argCount": 2,
          "args": [
            2,
            2
          ],
          "documentation": "@param {Real} capture\n@param {Real} max_fps\n@returns {Real}",
          "externalName": "__EXT_NATIVE__screen_capture_set_max_fps",
          "help": "",
          "hidden": false,
          "kind": 4,
          "name": "screen_capture_set_max_fps",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "screen_capture_set_pointer",
          "argCount": 2,
          "args": [
            2,
            2
          ],
          "documentation": "@param {Real} capture\n@param {Real} visible\n@returns {Real}",
          "externalName": "__EXT_NATIVE__screen_capture_set_pointer",
          "help": "",
          "hidden": false,
          "kind": 4,
          "name": "screen_capture_set_pointer",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "__screen_capture_set_graphics",
          "argCount": 2,
          "args": [
            2,
            2
          ],
          "documentation": "@param {Real} device\n@param {Real} context\n@returns {Real}",
          "externalName": "__EXT_NATIVE____screen_capture_set_graphics",
          "help": "",
          "hidden": false,
          "kind": 4,
          "name": "__screen_capture_set_graphics",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "__screen_capture_poll",
          "argCount": 2,
          "args": [
            2,
            2
          ],
          "documentation": "@param {Real} capture\n@param {Real} again\n@returns {Real}",
          "externalName": "__EXT_NATIVE____screen_capture_poll",
          "help": "",
          "hidden": false,
          "kind": 4,
          "name": "__screen_capture_poll",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "__screen_capture_is_hdr",
          "argCount": 1,
          "args": [
            2
          ],
          "documentation": "@param {Real} capture\n@returns {Real}",
          "externalName": "__EXT_NATIVE____screen_capture_is_hdr",
          "help": "",
          "hidden": false,
          "kind": 4,
          "name": "__screen_capture_is_hdr",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "__screen_capture_draw_target",
          "argCount": 2,
          "args": [
            2,
            2
          ],
          "documentation": "@param {Real} capture\n@param {Real} mode\n@returns {Real}",
          "externalName": "__EXT_NATIVE____screen_capture_draw_target",
          "help": "",
          "hidden": false,
          "kind": 4,
          "name": "__screen_capture_draw_target",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "__GMScreenCapture_invocation_handler",
          "argCount": 2,
          "args": [
            1,
            2
          ],
          "documentation": "@param {Pointer} _buffer_ptr\n@param {Real} _buffer_size",
          "externalName": "__EXT_NATIVE__GMScreenCapture_invocation_handler",
          "help": "",
          "hidden": true,
          "kind": 4,
          "name": "__GMScreenCapture_invocation_handler",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        }
      ],
      "init": "",
      "kind": 4,
      "name": "",
      "origname": "",
      "ProxyFiles": [
        {
          "$GMProxyFile": "",
          "%Name": "GMScreenCapture.js",
          "name": "GMScreenCapture.js",
          "resourceType": "GMProxyFile",
          "resourceVersion": "2.0",
          "TargetMask": 5
        },
        {
          "$GMProxyFile": "",
          "%Name": "GMScreenCapture.dll",
          "name": "GMScreenCapture.dll",
          "resourceType": "GMProxyFile",
          "resourceVersion": "2.0",
          "TargetMask": 6
        },
        {
          "$GMProxyFile": "",
          "%Name": "libGMScreenCapture.dylib",
          "name": "libGMScreenCapture.dylib",
          "resourceType": "GMProxyFile",
          "resourceVersion": "2.0",
          "TargetMask": 1
        },
        {
          "$GMProxyFile": "",
          "%Name": "libGMScreenCapture.so",
          "name": "libGMScreenCapture.so",
          "resourceType": "GMProxyFile",
          "resourceVersion": "2.0",
          "TargetMask": 7
        }
      ],
      "resourceType": "GMExtensionFile",
      "resourceVersion": "2.0",
      "uncompress": false,
      "usesRunnerInterface": false
    }
  ],
  "gradleinject": null,
  "hasConvertedCodeInjection": true,
  "helpfile": "",
  "HTML5CodeInjection": "",
  "html5Props": false,
  "IncludedResources": [],
  "installdir": "",
  "iosCocoaPodDependencies": "",
  "iosCocoaPods": "",
  "ioscodeinjection": "",
  "iosdelegatename": "",
  "iosplistinject": "",
  "iosProps": true,
  "iosSystemFrameworkEntries": [
    {
      "$GMExtensionFrameworkEntry": "",
      "%Name": "Foundation.framework",
      "embed": 0,
      "name": "Foundation.framework",
      "resourceType": "GMExtensionFrameworkEntry",
      "resourceVersion": "2.0",
      "weakReference": false
    }
  ],
  "iosThirdPartyFrameworkEntries": [
    {
      "$GMExtensionFrameworkEntry": "",
      "%Name": "GMScreenCapture.xcframework",
      "embed": 0,
      "name": "GMScreenCapture.xcframework",
      "resourceType": "GMExtensionFrameworkEntry",
      "resourceVersion": "2.0",
      "weakReference": false
    }
  ],
  "license": "Zlib",
  "maccompilerflags": "",
  "maclinkerflags": "-ObjC",
  "macsourcedir": "",
  "name": "GMScreenCapture",
  "options": [],
  "optionsFile": "options.json",
  "packageId": "",
  "parent": {
    "name": "GMScreenCapture",
    "path": "folders/GMScreenCapture.yy"
  },
  "productId": "",
  "resourceType": "GMExtension",
  "resourceVersion": "2.0",
  "sourcedir": "",
  "supportedTargets": -1,
  "tvosclassname": null,
  "tvosCocoaPodDependencies": "",
  "tvosCocoaPods": "",
  "tvoscodeinjection": "",
  "tvosdelegatename": null,
  "tvosmaccompilerflags": "",
  "tvosmaclinkerflags": "",
  "tvosplistinject": null,
  "tvosProps": false,
  "tvosSystemFrameworkEntries": [],
  "tvosThirdPartyFrameworkEntries": []
}
