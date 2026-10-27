# Isla.Wave: waves, looping keyframes, springs and tweens written straight into QML properties, stepped by one window's frames (Oscillator, Cycle, ShaderClock, FrameSpring, FrameTween), with Cycle's easing test.
# WindowClock, one window's frames as a clock, also steps Isla.Viewer's
# motion: a static library with hidden symbols linked into both plugins,
# so neither binds to the other's copy (each keeps its own clock per window).
qt_add_library(islawindowclock STATIC src/windowclock.h src/windowclock.cpp)
set_target_properties(islawindowclock PROPERTIES
    POSITION_INDEPENDENT_CODE ON
    CXX_VISIBILITY_PRESET hidden
    VISIBILITY_INLINES_HIDDEN ON
)
target_include_directories(islawindowclock PUBLIC src)
target_link_libraries(islawindowclock PUBLIC Qt6::Core Qt6::Gui Qt6::Quick)

qt_add_qml_module(islawave
    URI Isla.Wave
    VERSION 1.0
    PLUGIN_TARGET islawave
    OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/Isla/Wave"
    SOURCES src/oscillator.h src/oscillator.cpp src/cycle.h src/cycle.cpp src/shaderclock.h src/shaderclock.cpp
        src/glide/framespring.h src/glide/framespring.cpp src/glide/frametween.h src/glide/frametween.cpp
)
target_include_directories(islawave PRIVATE src src/glide)
target_link_libraries(islawave PRIVATE Qt6::Core Qt6::Gui Qt6::Qml Qt6::Quick islawindowclock)

install(TARGETS islawave LIBRARY DESTINATION "${QML_INSTALL_DIR}/Isla/Wave")
install(FILES
    "${CMAKE_BINARY_DIR}/Isla/Wave/qmldir"
    "${CMAKE_BINARY_DIR}/Isla/Wave/islawave.qmltypes"
    DESTINATION "${QML_INSTALL_DIR}/Isla/Wave"
)

# ISLA_WAVE_TESTS: flake.nix's isla-native-wave check turns it on; the
# package's own build builds no test.
option(ISLA_WAVE_TESTS "Build Isla.Wave's tests" OFF)
if(BUILD_TESTING AND ISLA_WAVE_TESTS)
    find_package(Qt6 REQUIRED COMPONENTS Test)
    add_executable(cycletest tests/cycletest.cpp)
    target_link_libraries(cycletest PRIVATE Qt6::Core Qt6::Qml Qt6::Test)
    add_dependencies(cycletest islawave)
    # The module from this build, not an installed one.
    target_compile_definitions(cycletest PRIVATE ISLA_WAVE_BUILD_QML="${CMAKE_BINARY_DIR}")
    add_test(NAME cycletest COMMAND cycletest)
    # Qt's own QML modules (QtQml): a Nix build has them in qtdeclarative's
    # store path, which no import path names; the check passes it.
    set(ISLA_QT_QML "" CACHE PATH "Qt's QML modules, for the tests")
    if(ISLA_QT_QML)
        set_tests_properties(cycletest PROPERTIES ENVIRONMENT "QML_IMPORT_PATH=${ISLA_QT_QML}")
    endif()
endif()
