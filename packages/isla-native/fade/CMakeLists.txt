# Isla.Fade: the theme's color crossfade (TokenFade).
qt_add_qml_module(islafade
    URI Isla.Fade
    VERSION 1.0
    PLUGIN_TARGET islafade
    OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/Isla/Fade"
    SOURCES src/tokenfade.h src/tokenfade.cpp
)
target_include_directories(islafade PRIVATE src)
target_link_libraries(islafade PRIVATE Qt6::Core Qt6::Gui Qt6::Qml Qt6::Quick)

install(TARGETS islafade LIBRARY DESTINATION "${QML_INSTALL_DIR}/Isla/Fade")
install(FILES
    "${CMAKE_BINARY_DIR}/Isla/Fade/qmldir"
    "${CMAKE_BINARY_DIR}/Isla/Fade/islafade.qmltypes"
    DESTINATION "${QML_INSTALL_DIR}/Isla/Fade"
)
