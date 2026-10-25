# Isla.Wallpaper: moving wallpapers' posters (PosterWriter) and the built-in shaders as .qsb resources; their clock is Isla.Wave's ShaderClock.
find_package(Qt6 REQUIRED COMPONENTS ShaderTools)

qt_add_qml_module(islawallpaper
    URI Isla.Wallpaper
    VERSION 1.0
    PLUGIN_TARGET islawallpaper
    OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/Isla/Wallpaper"
    SOURCES src/posterwriter.h src/posterwriter.cpp
)
target_include_directories(islawallpaper PRIVATE src)
target_link_libraries(islawallpaper PRIVATE Qt6::Core Qt6::Gui Qt6::Qml Qt6::Quick)

# Compiled by the pinned Qt's qsb at build time, into the plugin's own
# resources: qrc:/isla/wallpaper/shaders/<name>.frag.qsb, there once the
# plugin is loaded. Linux only, so no HLSL or Metal.
qt_add_shaders(islawallpaper "islawallpaper_shaders"
    PREFIX "/isla/wallpaper"
    NOHLSL
    NOMSL
    FILES
        shaders/aurora.frag
        shaders/drift.frag
        shaders/mesh.frag
        shaders/tide.frag
)

install(TARGETS islawallpaper LIBRARY DESTINATION "${QML_INSTALL_DIR}/Isla/Wallpaper")
install(FILES
    "${CMAKE_BINARY_DIR}/Isla/Wallpaper/qmldir"
    "${CMAKE_BINARY_DIR}/Isla/Wallpaper/islawallpaper.qmltypes"
    DESTINATION "${QML_INSTALL_DIR}/Isla/Wallpaper"
)
