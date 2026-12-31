# Isla.I18n: the shell's translation catalogs (text/<language>/*.json, built in) and the QML type that loads one.
find_package(Qt6 REQUIRED COMPONENTS LinguistTools)
find_package(Python3 REQUIRED COMPONENTS Interpreter)

qt_add_qml_module(islai18n
    URI Isla.I18n
    VERSION 1.0
    PLUGIN_TARGET islai18n
    OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/Isla/I18n"
    SOURCES src/translator.h src/translator.cpp src/locales.h src/locales.cpp
)
target_include_directories(islai18n PRIVATE src)
target_link_libraries(islai18n PRIVATE Qt6::Core Qt6::Qml)

# A new language is a new text/<code>/ folder; nothing lists them.
file(GLOB islaTexts CONFIGURE_DEPENDS "${CMAKE_CURRENT_SOURCE_DIR}/text/*/*.json")
set_property(DIRECTORY APPEND PROPERTY CMAKE_CONFIGURE_DEPENDS ${islaTexts} build_catalogs.py)
set(islaCatalogDir "${CMAKE_CURRENT_BINARY_DIR}/catalogs")
execute_process(
    COMMAND "${Python3_EXECUTABLE}" "${CMAKE_CURRENT_SOURCE_DIR}/build_catalogs.py"
        "${CMAKE_CURRENT_SOURCE_DIR}/text" "${islaCatalogDir}"
    COMMAND_ERROR_IS_FATAL ANY
)
file(GLOB islaCatalogs "${islaCatalogDir}/isla_*.ts")
qt_add_lrelease(islai18n TS_FILES ${islaCatalogs} OPTIONS -idbased QM_FILES_OUTPUT_VARIABLE islaQm)
foreach(qm IN LISTS islaQm)
    get_filename_component(name "${qm}" NAME)
    set_source_files_properties("${qm}" PROPERTIES QT_RESOURCE_ALIAS "${name}")
endforeach()
qt_add_resources(islai18n islacatalogs PREFIX "/isla/i18n" FILES ${islaQm})

install(TARGETS islai18n LIBRARY DESTINATION "${QML_INSTALL_DIR}/Isla/I18n")
install(FILES
    "${CMAKE_BINARY_DIR}/Isla/I18n/qmldir"
    "${CMAKE_BINARY_DIR}/Isla/I18n/islai18n.qmltypes"
    DESTINATION "${QML_INSTALL_DIR}/Isla/I18n"
)

# ISLA_I18N_TESTS: flake.nix's isla-native check turns it on.
option(ISLA_I18N_TESTS "Build Isla.I18n's tests" OFF)
if(BUILD_TESTING AND ISLA_I18N_TESTS)
    add_subdirectory(tests)
endif()
