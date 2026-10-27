# Isla.Viewer: Isla Viewer's pictures (ViewImage) and videos (ViewVideo) through the sandboxed isla-wallpaper-player's View and Watch modes, with the sound played by QAudioSink, zoom and pan (ViewPort), the minimap and the seek bar's position; and the tests of the picture checks and ViewPort's math.
find_package(Qt6 REQUIRED COMPONENTS Multimedia)

qt_add_qml_module(islaviewer
    URI Isla.Viewer
    VERSION 1.0
    PLUGIN_TARGET islaviewer
    OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/Isla/Viewer"
    SOURCES
        src/feed/devicescale.h
        src/feed/viewerrors.h src/feed/viewerrors.cpp
        src/feed/fileopen.h src/feed/fileopen.cpp
        src/feed/framefeed.h src/feed/framefeed.cpp
        src/feed/watchlink.h src/feed/watchlink.cpp src/feed/watchpackets.cpp
        src/image/imagetexture.h
        src/image/pngexport.h src/image/pngexport.cpp
        src/image/imageexport.h src/image/imageexport.cpp
        src/image/viewimage.h src/image/viewimage.cpp src/image/viewimageview.cpp
        src/video/pcmsink.h src/video/pcmsink.cpp
        src/video/syncprobe.h src/video/syncprobe.cpp
        src/video/viewvideo.h src/video/viewvideo.cpp src/video/viewvideoplayer.cpp
        src/port/portmath.h src/port/portmath.cpp
        src/port/viewport.h src/port/viewport.cpp src/port/viewportinput.cpp
        src/minimap/minimapnode.h src/minimap/minimapnode.cpp
        src/minimap/viewminimap.h src/minimap/viewminimap.cpp
        src/progress/viewprogress.h src/progress/viewprogress.cpp
)
# Hidden too (Qt exports the plugin's entry points itself): nothing of
# this plugin, its metatypes included, binds to another plugin's symbols.
set_target_properties(islaviewer PROPERTIES CXX_VISIBILITY_PRESET hidden VISIBILITY_INLINES_HIDDEN ON)
target_include_directories(islaviewer PRIVATE src/feed src/image src/video src/port src/minimap src/progress)
# The video client and WindowClock as Isla.Wallpaper and Isla.Wave link
# them (static, hidden); QtMultimedia for QAudioSink alone.
target_link_libraries(islaviewer PRIVATE Qt6::Core Qt6::Gui Qt6::Qml Qt6::Quick Qt6::Multimedia islavideoclient islawindowclock)

install(TARGETS islaviewer LIBRARY DESTINATION "${QML_INSTALL_DIR}/Isla/Viewer")
install(FILES
    "${CMAKE_BINARY_DIR}/Isla/Viewer/qmldir"
    "${CMAKE_BINARY_DIR}/Isla/Viewer/islaviewer.qmltypes"
    DESTINATION "${QML_INSTALL_DIR}/Isla/Viewer"
)

# ISLA_VIEWER_TESTS: flake.nix's isla-native-viewer check turns it on;
# the package's own build builds no test.
option(ISLA_VIEWER_TESTS "Build Isla.Viewer's tests" OFF)
if(BUILD_TESTING AND ISLA_VIEWER_TESTS)
    find_package(Qt6 REQUIRED COMPONENTS Test)
    add_executable(picturefiletest tests/picturefiletest.cpp src/feed/viewerrors.h src/feed/viewerrors.cpp)
    target_include_directories(picturefiletest PRIVATE src/feed)
    target_link_libraries(picturefiletest PRIVATE Qt6::Core Qt6::Test islavideoclient)
    add_test(NAME picturefiletest COMMAND picturefiletest)
    add_executable(portmathtest tests/portmathtest.cpp src/port/portmath.h src/port/portmath.cpp)
    target_include_directories(portmathtest PRIVATE src/port)
    target_link_libraries(portmathtest PRIVATE Qt6::Core Qt6::Test)
    add_test(NAME portmathtest COMMAND portmathtest)
endif()
