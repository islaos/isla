# isla-wallpaper-player: Isla's sandboxed decoder for video wallpapers and the viewer's pictures and videos, its headless test client and its fuzz harness.
cmake_minimum_required(VERSION 3.21)
project(isla-wallpaper-player LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

option(ISLA_PLAYER_BUILD "the player itself" ON)
option(ISLA_PLAYER_TOOLS "the headless test client (isla-wallpaper-headless)" OFF)
option(ISLA_PLAYER_FUZZ "the libFuzzer harness and its run as a test (clang only)" OFF)

add_compile_options(-Wall -Wextra -Wshadow -Wnon-virtual-dtor -Wformat=2 -Wimplicit-fallthrough -Wcast-qual)

# The protocol (shared with isla-native) and the player's pure core: no
# mpv, no GPU, so the fuzz harness links them alone.
add_library(wallproto STATIC proto/wallproto.cpp proto/intake.cpp)
target_include_directories(wallproto PUBLIC proto)
add_library(player-core STATIC src/core/session.cpp src/core/policy.cpp)
target_link_libraries(player-core PUBLIC wallproto)

find_package(PkgConfig REQUIRED)

if(ISLA_PLAYER_BUILD)
    pkg_check_modules(PLAYER REQUIRED IMPORTED_TARGET egl libseccomp)
    # libmpv directly: mpv.pc's private requirements (Wayland, X11, ...)
    # are libmpv's own business, not this build's.
    find_path(MPV_INCLUDE_DIR mpv/render.h REQUIRED)
    find_library(MPV_LIBRARY mpv REQUIRED)
    add_executable(isla-wallpaper-player
        src/main.cpp
        src/sys/channel.cpp
        src/sys/memfd.cpp
        src/sys/landlock.cpp
        src/sys/limits.cpp
        src/sys/seccomp/seccomp.cpp
        src/media/media.cpp
        src/media/options.cpp
        src/media/probe.cpp
        src/media/header.cpp
        src/gl/gpu.cpp
        src/modes/common.cpp
        src/modes/pool.cpp
        src/modes/play.cpp
        src/modes/soft.cpp
        src/modes/view.cpp
        src/modes/watch.cpp)
    target_include_directories(isla-wallpaper-player PRIVATE ${MPV_INCLUDE_DIR})
    target_link_libraries(isla-wallpaper-player PRIVATE player-core PkgConfig::PLAYER ${MPV_LIBRARY})
    install(TARGETS isla-wallpaper-player RUNTIME DESTINATION bin)
endif()

if(ISLA_PLAYER_TOOLS)
    pkg_check_modules(HEADLESS REQUIRED IMPORTED_TARGET egl opengl)
    add_executable(isla-wallpaper-headless
        tools/headless/main.cpp
        tools/headless/client.cpp
        tools/headless/viewer.cpp
        tools/headless/importer.cpp
        tools/headless/logpipe.cpp
        tools/headless/check.cpp)
    target_link_libraries(isla-wallpaper-headless PRIVATE wallproto PkgConfig::HEADLESS)
    # The flood test player: the player's GL pool, then valid frames (or
    # stderr) as fast as it can; its name picks the variant.
    add_executable(isla-wallpaper-flood tools/flood/flood.cpp src/gl/gpu.cpp src/sys/memfd.cpp)
    target_link_libraries(isla-wallpaper-flood PRIVATE wallproto PkgConfig::HEADLESS)
    install(TARGETS isla-wallpaper-headless isla-wallpaper-flood RUNTIME DESTINATION bin)
    install(CODE "
        foreach(variant frames log)
            file(CREATE_LINK isla-wallpaper-flood
                \"\$ENV{DESTDIR}\${CMAKE_INSTALL_PREFIX}/bin/isla-wallpaper-flood-\${variant}\" SYMBOLIC)
        endforeach()")
endif()

if(ISLA_PLAYER_FUZZ)
    enable_testing()
    add_subdirectory(fuzz)
endif()
