set(SRC_DIR ${CMAKE_CURRENT_LIST_DIR})

# GameMaker iOS integration (optional)
set(EXT_GM_XCODEPROJ_OVERRIDE "/ABS/PATH/TO/GAME.xcodeproj" CACHE STRING "" FORCE)
set(EXT_GM_APP_TARGET_OVERRIDE "" CACHE STRING "" FORCE)

# Public headers of the iOS xcframework
set(EXT_PUBLIC_HEADERS_IOS
    "${CMAKE_SOURCE_DIR}/src/ios/${PROJECT_NAME}_ios.h;${CMAKE_SOURCE_DIR}/code_gen/ios/${PROJECT_NAME}Internal_ios.h"
    CACHE STRING "Semicolon-separated list of public headers to embed in the iOS xcframework")
set(EXT_PUBLIC_HEADERS_TVOS "" CACHE STRING "Semicolon-separated list of public headers to embed in the tvOS xcframework")

# No folder names of the computer that built it inside the library
if(MSVC)
  target_link_options(${PROJECT_NAME} PRIVATE "/pdbaltpath:%_PDB%")
else()
  target_compile_options(${PROJECT_NAME} PRIVATE "-ffile-prefix-map=${CMAKE_SOURCE_DIR}=.")
endif()

# Only for this repo's own tests: lets an environment variable choose the older way to capture. Never in a released library
option(GSC_TEST_BUILD "Build with the test switches" OFF)
if(GSC_TEST_BUILD)
  target_compile_definitions(${PROJECT_NAME} PRIVATE GSC_TEST_BUILD)
  if(MSVC)  # names in the call stacks that tests/lib_test.cpp prints
    target_compile_options(${PROJECT_NAME} PRIVATE /Zi)
    target_link_options(${PROJECT_NAME} PRIVATE /DEBUG /OPT:REF /OPT:ICF)
  endif()
endif()

# The engine is the same everywhere; each platform has its own files
file(GLOB TARGET_SRCS CONFIGURE_DEPENDS "${SRC_DIR}/native/*.cpp" "${SRC_DIR}/core/*.cpp")
if(EXTGEN_IS_IOS)
  list(APPEND TARGET_SRCS "${SRC_DIR}/ios/${PROJECT_NAME}_ios.mm" "${SRC_DIR}/platform/gsc_none.cpp")
elseif(ANDROID)
  list(APPEND TARGET_SRCS "${SRC_DIR}/platform/gsc_none.cpp")
  # Android 15+ devices with 16 KB memory pages (required by Google Play)
  target_link_options(${PROJECT_NAME} PRIVATE "-Wl,-z,max-page-size=16384")
elseif(WIN32)
  file(GLOB WIN_SRCS CONFIGURE_DEPENDS "${SRC_DIR}/platform/gsc_win*.cpp")
  list(APPEND TARGET_SRCS ${WIN_SRCS} "${SRC_DIR}/graphics/gsc_d3d11.cpp")
  target_compile_options(${PROJECT_NAME} PRIVATE /utf-8 /bigobj)
  target_compile_definitions(${PROJECT_NAME} PRIVATE UNICODE _UNICODE NOMINMAX)
  target_link_libraries(${PROJECT_NAME} PRIVATE user32 gdi32 dwmapi d3d11 dxgi dxguid ole32 windowsapp)
elseif(APPLE)
  list(APPEND TARGET_SRCS "${SRC_DIR}/platform/gsc_mac.mm" "${SRC_DIR}/graphics/gsc_gl.cpp")
  set_source_files_properties("${SRC_DIR}/platform/gsc_mac.mm" TARGET_DIRECTORY ${PROJECT_NAME} PROPERTIES COMPILE_OPTIONS "-fobjc-arc")
  set_source_files_properties("${SRC_DIR}/graphics/gsc_gl.cpp" TARGET_DIRECTORY ${PROJECT_NAME} PROPERTIES COMPILE_DEFINITIONS "GL_SILENCE_DEPRECATION")
  # ScreenCaptureKit came with macOS 12.3: weak, so a game still starts on macOS 11
  target_link_libraries(${PROJECT_NAME} PRIVATE "-framework AppKit" "-framework CoreGraphics" "-framework CoreMedia" "-framework CoreVideo"
    "-framework IOSurface" "-framework OpenGL" "-weak_framework ScreenCaptureKit")
else()
  list(APPEND TARGET_SRCS "${SRC_DIR}/platform/gsc_linux.cpp" "${SRC_DIR}/platform/gsc_linux_portal.cpp" "${SRC_DIR}/graphics/gsc_gl.cpp")
  find_package(Threads REQUIRED)
  # D-Bus and PipeWire are opened when they are used: only their headers are needed here
  find_package(PkgConfig REQUIRED)
  pkg_check_modules(PW REQUIRED libpipewire-0.3)
  pkg_check_modules(DBUS REQUIRED dbus-1)
  target_include_directories(${PROJECT_NAME} SYSTEM PRIVATE ${PW_INCLUDE_DIRS} ${DBUS_INCLUDE_DIRS})
  target_link_libraries(${PROJECT_NAME} PRIVATE xcb GL Threads::Threads ${CMAKE_DL_LIBS})
endif()
target_sources(${PROJECT_NAME} PRIVATE ${TARGET_SRCS})
target_include_directories(${PROJECT_NAME} PRIVATE "${SRC_DIR}" "${SRC_DIR}/native" "${SRC_DIR}/core")
