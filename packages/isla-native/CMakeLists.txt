# isla-native: Isla's C++ QML modules outside Quickshell's build, one directory per module.
cmake_minimum_required(VERSION 3.21)
project(isla-native LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_AUTOMOC ON)

add_compile_options(-Wall -Wextra -Wshadow -Wnon-virtual-dtor -Wformat=2 -Wimplicit-fallthrough -Wcast-qual)

find_package(Qt6 6.5 REQUIRED COMPONENTS Core Gui Qml Quick)
qt_standard_project_setup(REQUIRES 6.5)

set(QML_INSTALL_DIR "lib/qt-6/qml" CACHE STRING "Where each module's directory is installed")

# BUILD_TESTING and ctest: a module's tests run in the package's check phase.
include(CTest)

# One line per module: its directory holds its CMakeLists.txt and src/.
add_subdirectory(fade)
add_subdirectory(graph)
add_subdirectory(i18n)
add_subdirectory(ink)
add_subdirectory(playback)
add_subdirectory(scroll)
add_subdirectory(emoji)
add_subdirectory(text)
add_subdirectory(probe)
add_subdirectory(wave)
add_subdirectory(wallpaper)
# After wave and wallpaper: it links their WindowClock and video client.
add_subdirectory(viewer)
