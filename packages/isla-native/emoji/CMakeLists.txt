# Isla.Emoji: the launcher's emoji search (EmojiSearch, its EmojiModel), with its parity test against the JavaScript it replaced and its model's update test.
# The parse and the ranking, Qt Core only: the plugin and the test share them.
add_library(islaemojicore STATIC
    src/jstext.h src/jstext.cpp
    src/emojiindex.h src/emojiindex.cpp
    src/emojirank.h src/emojirank.cpp
)
set_target_properties(islaemojicore PROPERTIES POSITION_INDEPENDENT_CODE ON)
target_include_directories(islaemojicore PUBLIC src)
target_link_libraries(islaemojicore PUBLIC Qt6::Core)

qt_add_qml_module(islaemoji
    URI Isla.Emoji
    VERSION 1.0
    PLUGIN_TARGET islaemoji
    OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/Isla/Emoji"
    SOURCES src/emojimodel.h src/emojimodel.cpp src/emojisearch.h src/emojisearch.cpp
)
target_link_libraries(islaemoji PRIVATE islaemojicore Qt6::Core Qt6::Qml)

install(TARGETS islaemoji LIBRARY DESTINATION "${QML_INSTALL_DIR}/Isla/Emoji")
install(FILES
    "${CMAKE_BINARY_DIR}/Isla/Emoji/qmldir"
    "${CMAKE_BINARY_DIR}/Isla/Emoji/islaemoji.qmltypes"
    DESTINATION "${QML_INSTALL_DIR}/Isla/Emoji"
)

# ISLA_EMOJI_TEST names emoji-test.txt: flake.nix's isla-native-emoji
# check sets it to the package's passthru.emojiTest. Unset (the package's
# own build), no test is built.
set(ISLA_EMOJI_TEST "" CACHE FILEPATH "emoji-test.txt, for the tests")
if(BUILD_TESTING AND ISLA_EMOJI_TEST)
    find_package(Qt6 REQUIRED COMPONENTS Test)
    add_executable(emojiparity tests/emojiparity.cpp)
    target_compile_definitions(emojiparity PRIVATE EMOJI_REFERENCE="${CMAKE_CURRENT_SOURCE_DIR}/tests/emoji-reference.js")
    target_link_libraries(emojiparity PRIVATE islaemojicore Qt6::Core Qt6::Qml Qt6::Test)
    add_executable(emojimodeltest tests/emojimodeltest.cpp src/emojimodel.h src/emojimodel.cpp)
    target_link_libraries(emojimodeltest PRIVATE islaemojicore Qt6::Core Qt6::Qml Qt6::Test)
    add_test(NAME emojiparity COMMAND emojiparity)
    add_test(NAME emojimodeltest COMMAND emojimodeltest)
    # generatedQueries is one Qt Test function over about 8500 full result
    # lists, about 90 s on an idle machine: a 20 min watchdog instead of
    # Qt Test's 5 min, so a loaded builder does not abort it. ctest's own
    # 25 min timeout (DartConfiguration's 1500 s) stays above it.
    set_tests_properties(emojiparity PROPERTIES ENVIRONMENT "ISLA_EMOJI_TEST=${ISLA_EMOJI_TEST};QTEST_FUNCTION_TIMEOUT=1200000")
    set_tests_properties(emojimodeltest PROPERTIES ENVIRONMENT "ISLA_EMOJI_TEST=${ISLA_EMOJI_TEST}")
endif()
