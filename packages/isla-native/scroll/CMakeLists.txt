# Isla.Scroll: the long lists' row window (RowWindow) and scroll thumb (ScrollThumb), both following a spring's offset in C++.
qt_add_qml_module(islascroll
    URI Isla.Scroll
    VERSION 1.0
    PLUGIN_TARGET islascroll
    OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/Isla/Scroll"
    SOURCES
        src/follow.h
        src/rowwindow.h src/rowwindow.cpp
        src/scrollthumb.h src/scrollthumb.cpp
)
target_include_directories(islascroll PRIVATE src)
target_link_libraries(islascroll PRIVATE Qt6::Core Qt6::Gui Qt6::Qml Qt6::Quick)

install(TARGETS islascroll LIBRARY DESTINATION "${QML_INSTALL_DIR}/Isla/Scroll")
install(FILES
    "${CMAKE_BINARY_DIR}/Isla/Scroll/qmldir"
    "${CMAKE_BINARY_DIR}/Isla/Scroll/islascroll.qmltypes"
    DESTINATION "${QML_INSTALL_DIR}/Isla/Scroll"
)
