# Isla.Ink: Annotate's strokes as scene graph geometry (InkCanvas), the selection over the frozen screen (InkSelect: Capture's area and region, Annotate's crop), the flattened PNG's encoding off the GUI thread (InkExport), and a wait for a window's next frames (FrameGate).
qt_add_qml_module(islaink
    URI Isla.Ink
    VERSION 1.0
    PLUGIN_TARGET islaink
    OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/Isla/Ink"
    SOURCES
        src/inkcanvas.h src/inkcanvas.cpp
        src/geometry/inkmesh.h src/geometry/inkmesh.cpp
        src/geometry/inkstroke.h src/geometry/inkstroke.cpp
        src/geometry/inknodes.h src/geometry/inknodes.cpp
        src/inklatency.h src/inklatency.cpp
        src/inkexport.h src/inkexport.cpp
        src/inkselect.h src/inkselect.cpp
        src/geometry/selectpaint.h src/geometry/selectpaint.cpp
        src/framegate.h src/framegate.cpp
)
target_include_directories(islaink PRIVATE src src/geometry)
target_link_libraries(islaink PRIVATE Qt6::Core Qt6::Gui Qt6::Qml Qt6::Quick)

install(TARGETS islaink LIBRARY DESTINATION "${QML_INSTALL_DIR}/Isla/Ink")
install(FILES
    "${CMAKE_BINARY_DIR}/Isla/Ink/qmldir"
    "${CMAKE_BINARY_DIR}/Isla/Ink/islaink.qmltypes"
    DESTINATION "${QML_INSTALL_DIR}/Isla/Ink"
)
