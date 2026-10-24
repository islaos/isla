# Isla.Graph: the System glance's live graphs (Sparkline).
qt_add_qml_module(islagraph
    URI Isla.Graph
    VERSION 1.0
    PLUGIN_TARGET islagraph
    OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/Isla/Graph"
    SOURCES src/sparkline.h src/sparkline.cpp
)
target_include_directories(islagraph PRIVATE src)
target_link_libraries(islagraph PRIVATE Qt6::Core Qt6::Gui Qt6::Qml Qt6::Quick)

install(TARGETS islagraph LIBRARY DESTINATION "${QML_INSTALL_DIR}/Isla/Graph")
install(FILES
    "${CMAKE_BINARY_DIR}/Isla/Graph/qmldir"
    "${CMAKE_BINARY_DIR}/Isla/Graph/islagraph.qmltypes"
    DESTINATION "${QML_INSTALL_DIR}/Isla/Graph"
)
