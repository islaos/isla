# translatortest: the locale fallback, and a QML file retranslated with a test catalog.
find_package(Qt6 REQUIRED COMPONENTS Test)
add_executable(translatortest translatortest.cpp ../src/locales.cpp)
target_include_directories(translatortest PRIVATE ../src)
target_link_libraries(translatortest PRIVATE Qt6::Core Qt6::Qml Qt6::Test)
add_dependencies(translatortest islai18n)

qt_add_lrelease(translatortest TS_FILES data/isla_en.ts data/isla_xx.ts OPTIONS -idbased QM_FILES_OUTPUT_VARIABLE testQm)
target_compile_definitions(translatortest PRIVATE
    ISLA_I18N_BUILD_QML="${CMAKE_BINARY_DIR}"
    ISLA_I18N_DATA="${CMAKE_CURRENT_SOURCE_DIR}/data"
    ISLA_I18N_CATALOGS="${CMAKE_CURRENT_BINARY_DIR}"
)
add_test(NAME translatortest COMMAND translatortest)
set(ISLA_QT_QML "" CACHE PATH "Qt's QML modules, for the tests")
if(ISLA_QT_QML)
    set_tests_properties(translatortest PROPERTIES ENVIRONMENT "QML_IMPORT_PATH=${ISLA_QT_QML}")
endif()
