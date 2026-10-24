# Isla.Probe: dev only, the pointer handlers an item holds (HandlerProbe), for the scan of hidden views.
qt_add_qml_module(islaprobe
    URI Isla.Probe
    VERSION 1.0
    PLUGIN_TARGET islaprobe
    OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/Isla/Probe"
    SOURCES src/handlerprobe.h src/handlerprobe.cpp
)
target_include_directories(islaprobe PRIVATE src)
target_link_libraries(islaprobe PRIVATE Qt6::Core Qt6::Qml)

install(TARGETS islaprobe LIBRARY DESTINATION "${QML_INSTALL_DIR}/Isla/Probe")
install(FILES
    "${CMAKE_BINARY_DIR}/Isla/Probe/qmldir"
    "${CMAKE_BINARY_DIR}/Isla/Probe/islaprobe.qmltypes"
    DESTINATION "${QML_INSTALL_DIR}/Isla/Probe"
)
