# Isla.Playback: Spotify's playback clock with the lyric timeline (PlaybackClock) and the items it drives (ProgressEdge, LyricFill, BreakDot).
qt_add_qml_module(islaplayback
    URI Isla.Playback
    VERSION 1.0
    PLUGIN_TARGET islaplayback
    OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/Isla/Playback"
    SOURCES
        src/timeline/jstext.h src/timeline/jstext.cpp
        src/timeline/timeline.h src/timeline/timeline.cpp src/timeline/lyricsfile.cpp
        src/playbackclock.h src/playbackclock.cpp
        src/progressedge.h src/progressedge.cpp
        src/lyricfill.h src/lyricfill.cpp
        src/breakdot.h src/breakdot.cpp
)
target_include_directories(islaplayback PRIVATE src src/timeline)
target_link_libraries(islaplayback PRIVATE Qt6::Core Qt6::Gui Qt6::Qml Qt6::Quick)

install(TARGETS islaplayback LIBRARY DESTINATION "${QML_INSTALL_DIR}/Isla/Playback")
install(FILES
    "${CMAKE_BINARY_DIR}/Isla/Playback/qmldir"
    "${CMAKE_BINARY_DIR}/Isla/Playback/islaplayback.qmltypes"
    DESTINATION "${QML_INSTALL_DIR}/Isla/Playback"
)
