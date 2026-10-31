# Isla.Wallpaper: moving wallpapers' posters (PosterWriter), the built-in shaders as .qsb resources (their clock is Isla.Wave's ShaderClock), video wallpapers through the sandboxed isla-wallpaper-player, and the tests of FenceWait and VideoFile.
find_package(Qt6 REQUIRED COMPONENTS ShaderTools)
find_package(OpenGL REQUIRED COMPONENTS EGL)

# The player's protocol (packages/isla-wallpaper-player/proto), the same
# files the player and its fuzz harness compile (with MediaMagic, the
# island's sniff of a file's first bytes); default.nix passes its store path.
set(ISLA_WALLPAPER_PROTO "${CMAKE_CURRENT_SOURCE_DIR}/../../isla-wallpaper-player/proto" CACHE PATH "The player's protocol sources")

# The video client Isla.Wallpaper and Isla.Viewer share (the sandbox and
# its launch, the player's process and packets, the file checks, the frame
# import), one static library linked into both plugins. Hidden symbols:
# each plugin holds its own copy, so neither ever binds to the other's.
qt_add_library(islavideoclient STATIC
    src/video/player/fdlist.h src/video/player/videoerrors.h
    src/video/player/videofile.h src/video/player/videofile.cpp
    src/video/sandbox/launch.h src/video/sandbox/launch.cpp
    src/video/sandbox/scope.h src/video/sandbox/scope.cpp
    src/video/player/playerprocess.h src/video/player/playerprocess.cpp
    src/video/player/fencewait.h src/video/player/fencewait.cpp
    src/video/render/eglkit.h src/video/render/eglkit.cpp
    src/video/render/bufferset.h src/video/render/bufferset.cpp
    src/video/render/videonode.h src/video/render/videonode.cpp
    "${ISLA_WALLPAPER_PROTO}/wallproto.h" "${ISLA_WALLPAPER_PROTO}/wallproto.cpp"
    "${ISLA_WALLPAPER_PROTO}/intake.h" "${ISLA_WALLPAPER_PROTO}/intake.cpp"
    "${ISLA_WALLPAPER_PROTO}/mediamagic.h" "${ISLA_WALLPAPER_PROTO}/mediamagic.cpp"
)
set_target_properties(islavideoclient PROPERTIES
    POSITION_INDEPENDENT_CODE ON
    CXX_VISIBILITY_PRESET hidden
    VISIBILITY_INLINES_HIDDEN ON
)
target_include_directories(islavideoclient PUBLIC src/video/player src/video/render src/video/sandbox "${ISLA_WALLPAPER_PROTO}")
target_link_libraries(islavideoclient PUBLIC Qt6::Core Qt6::Gui Qt6::Quick OpenGL::EGL)

qt_add_qml_module(islawallpaper
    URI Isla.Wallpaper
    VERSION 1.0
    PLUGIN_TARGET islawallpaper
    OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/Isla/Wallpaper"
    SOURCES
        src/posterwriter.h src/posterwriter.cpp
        src/video/videowallpaper.h src/video/videowallpaper.cpp src/video/videowallpaperplayer.cpp
        src/video/videopreview.h src/video/videopreview.cpp
        src/video/videocheck.h src/video/videocheck.cpp
)
target_include_directories(islawallpaper PRIVATE src src/video)
target_link_libraries(islawallpaper PRIVATE Qt6::Core Qt6::Gui Qt6::Qml Qt6::Quick islavideoclient)

# Compiled by the pinned Qt's qsb at build time, into the plugin's own
# resources: qrc:/isla/wallpaper/shaders/<name>.frag.qsb, there once the
# plugin is loaded. Linux only, so no HLSL or Metal. The sources sit in
# family folders (fields, maps, scenes); OUTPUTS keeps every resource
# path flat, so Shaders.qml finds a shader by its name alone.
set(ISLA_WALLPAPER_SHADERS
    fields/agate fields/aurora fields/drift fields/halftone fields/mesh fields/reeded
    maps/gale maps/isobar maps/papercut maps/relief maps/tide
    scenes/dune scenes/dusk scenes/orbit scenes/range scenes/swell
)
set(ISLA_WALLPAPER_SHADER_FILES "")
set(ISLA_WALLPAPER_SHADER_OUTPUTS "")
foreach(shader IN LISTS ISLA_WALLPAPER_SHADERS)
    get_filename_component(shader_name "${shader}" NAME)
    list(APPEND ISLA_WALLPAPER_SHADER_FILES "shaders/${shader}.frag")
    list(APPEND ISLA_WALLPAPER_SHADER_OUTPUTS "shaders/${shader_name}.frag.qsb")
endforeach()
qt_add_shaders(islawallpaper "islawallpaper_shaders"
    PREFIX "/isla/wallpaper"
    NOHLSL
    NOMSL
    FILES ${ISLA_WALLPAPER_SHADER_FILES}
    OUTPUTS ${ISLA_WALLPAPER_SHADER_OUTPUTS}
)

install(TARGETS islawallpaper LIBRARY DESTINATION "${QML_INSTALL_DIR}/Isla/Wallpaper")
install(FILES
    "${CMAKE_BINARY_DIR}/Isla/Wallpaper/qmldir"
    "${CMAKE_BINARY_DIR}/Isla/Wallpaper/islawallpaper.qmltypes"
    DESTINATION "${QML_INSTALL_DIR}/Isla/Wallpaper"
)

# ISLA_WALLPAPER_TESTS: flake.nix's isla-native-wallpaper check turns it
# on; the package's own build builds no test.
option(ISLA_WALLPAPER_TESTS "Build Isla.Wallpaper's tests" OFF)
if(BUILD_TESTING AND ISLA_WALLPAPER_TESTS)
    find_package(Qt6 REQUIRED COMPONENTS Test)
    add_executable(fencewaittest tests/fencewaittest.cpp src/video/player/fencewait.h src/video/player/fencewait.cpp)
    target_include_directories(fencewaittest PRIVATE src/video/player)
    target_link_libraries(fencewaittest PRIVATE Qt6::Core Qt6::Test)
    add_test(NAME fencewaittest COMMAND fencewaittest)
    add_executable(videofiletest tests/videofiletest.cpp src/video/player/videofile.h src/video/player/videofile.cpp
        "${ISLA_WALLPAPER_PROTO}/mediamagic.h" "${ISLA_WALLPAPER_PROTO}/mediamagic.cpp")
    target_include_directories(videofiletest PRIVATE src/video/player "${ISLA_WALLPAPER_PROTO}")
    target_link_libraries(videofiletest PRIVATE Qt6::Core Qt6::Test)
    add_test(NAME videofiletest COMMAND videofiletest)
endif()
