# Isla.Wave: waves written straight into QML properties (Oscillator).
qt_add_qml_module(islawave
    URI Isla.Wave
    VERSION 1.0
    PLUGIN_TARGET islawave
    OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/Isla/Wave"
    SOURCES src/oscillator.h src/oscillator.cpp
)
target_include_directories(islawave PRIVATE src)
target_link_libraries(islawave PRIVATE Qt6::Core Qt6::Gui Qt6::Qml Qt6::Quick)

install(TARGETS islawave LIBRARY DESTINATION "${QML_INSTALL_DIR}/Isla/Wave")
install(FILES
    "${CMAKE_BINARY_DIR}/Isla/Wave/qmldir"
    "${CMAKE_BINARY_DIR}/Isla/Wave/islawave.qmltypes"
    DESTINATION "${QML_INSTALL_DIR}/Isla/Wave"
)
