# Isla.Text: what QML's TextEdit lacks: a line height (LineHeight) and its raw text (DocumentText).
qt_add_qml_module(islatext
    URI Isla.Text
    VERSION 1.0
    PLUGIN_TARGET islatext
    OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/Isla/Text"
    SOURCES src/lineheight.h src/lineheight.cpp src/documenttext.h src/documenttext.cpp
)
target_include_directories(islatext PRIVATE src)
target_link_libraries(islatext PRIVATE Qt6::Core Qt6::Gui Qt6::Qml Qt6::Quick)

install(TARGETS islatext LIBRARY DESTINATION "${QML_INSTALL_DIR}/Isla/Text")
install(FILES
    "${CMAKE_BINARY_DIR}/Isla/Text/qmldir"
    "${CMAKE_BINARY_DIR}/Isla/Text/islatext.qmltypes"
    DESTINATION "${QML_INSTALL_DIR}/Isla/Text"
)
