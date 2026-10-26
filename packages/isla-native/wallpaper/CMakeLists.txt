# Isla.Wallpaper: moving wallpapers' posters (PosterWriter), the built-in shaders as .qsb resources (their clock is Isla.Wave's ShaderClock), video wallpapers through the sandboxed isla-wallpaper-player, and the tests of FenceWait and VideoFile.
find_package(Qt6 REQUIRED COMPONENTS ShaderTools)
find_package(OpenGL REQUIRED COMPONENTS EGL)

# The player's protocol (packages/isla-wallpaper-player/proto), the same
# two files the player compiles; default.nix passes its store path.
set(ISLA_WALLPAPER_PROTO "${CMAKE_CURRENT_SOURCE_DIR}/../../isla-wallpaper-player/proto" CACHE PATH "The player's protocol sources")

qt_add_qml_module(islawallpaper
    URI Isla.Wallpaper
    VERSION 1.0
    PLUGIN_TARGET islawallpaper
    OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/Isla/Wallpaper"
    SOURCES
        src/posterwriter.h src/posterwriter.cpp
        src/video/player/fdlist.h src/video/player/videoerrors.h
        src/video/player/videofile.h src/video/player/videofile.cpp
        src/video/sandbox/launch.h src/video/sandbox/launch.cpp
        src/video/sandbox/scope.h src/video/sandbox/scope.cpp
        src/video/player/playerprocess.h src/video/player/playerprocess.cpp
        src/video/player/fencewait.h src/video/player/fencewait.cpp
        src/video/render/eglkit.h src/video/render/eglkit.cpp
        src/video/render/bufferset.h src/video/render/bufferset.cpp
        src/video/render/videonode.h src/video/render/videonode.cpp
        src/video/videowallpaper.h src/video/videowallpaper.cpp src/video/videowallpaperplayer.cpp
        src/video/videopreview.h src/video/videopreview.cpp
        src/video/videocheck.h src/video/videocheck.cpp
        "${ISLA_WALLPAPER_PROTO}/wallproto.h" "${ISLA_WALLPAPER_PROTO}/wallproto.cpp"
        "${ISLA_WALLPAPER_PROTO}/intake.h" "${ISLA_WALLPAPER_PROTO}/intake.cpp"
)
target_include_directories(islawallpaper PRIVATE src src/video src/video/player src/video/render src/video/sandbox "${ISLA_WALLPAPER_PROTO}")
target_link_libraries(islawallpaper PRIVATE Qt6::Core Qt6::Gui Qt6::Qml Qt6::Quick OpenGL::EGL)

# Compiled by the pinned Qt's qsb at build time, into the plugin's own
# resources: qrc:/isla/wallpaper/shaders/<name>.frag.qsb, there once the
# plugin is loaded. Linux only, so no HLSL or Metal.
qt_add_shaders(islawallpaper "islawallpaper_shaders"
    PREFIX "/isla/wallpaper"
    NOHLSL
    NOMSL
    FILES
        shaders/aurora.frag
        shaders/drift.frag
        shaders/mesh.frag
        shaders/tide.frag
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
    add_executable(videofiletest tests/videofiletest.cpp src/video/player/videofile.h src/video/player/videofile.cpp)
    target_include_directories(videofiletest PRIVATE src/video/player)
    target_link_libraries(videofiletest PRIVATE Qt6::Core Qt6::Test)
    add_test(NAME videofiletest COMMAND videofiletest)
endif()
