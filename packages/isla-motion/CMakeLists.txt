# Isla.Motion: Isla's native QML types (NativeSpring), built as a QML plugin.
cmake_minimum_required(VERSION 3.21)
project(isla-motion LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_AUTOMOC ON)

find_package(Qt6 6.5 REQUIRED COMPONENTS Core Qml Quick)
qt_standard_project_setup(REQUIRES 6.5)

set(QML_INSTALL_DIR "lib/qt-6/qml" CACHE STRING "Where the module's directory is installed")

qt_add_qml_module(islamotion
    URI Isla.Motion
    VERSION 1.0
    PLUGIN_TARGET islamotion
    OUTPUT_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/Isla/Motion"
    SOURCES src/spring.h src/spring.cpp
)
target_include_directories(islamotion PRIVATE src)
target_link_libraries(islamotion PRIVATE Qt6::Core Qt6::Qml Qt6::Quick)

install(TARGETS islamotion LIBRARY DESTINATION "${QML_INSTALL_DIR}/Isla/Motion")
install(FILES
    "${CMAKE_CURRENT_BINARY_DIR}/Isla/Motion/qmldir"
    "${CMAKE_CURRENT_BINARY_DIR}/Isla/Motion/islamotion.qmltypes"
    DESTINATION "${QML_INSTALL_DIR}/Isla/Motion"
)
