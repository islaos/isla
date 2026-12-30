pragma Singleton

// The launcher's emoji: Isla.Emoji's search over Unicode's emoji-test.txt, made the first time emoji mode opens; without the module, emoji mode says it is unavailable.
import QtQuick
import Quickshell

// ISLA_EMOJI_TEST is the file's path (modules/home.nix sets it to nixpkgs'
// unicode-emoji). Nothing imports Isla.Emoji by name but EmojiNative.qml,
// loaded here by URL at the first search: a shell whose QML_IMPORT_PATH
// lacks the module still loads, and only emoji mode is lost. `model`
// answers the latest search only (roles emoji and name).
Singleton {
    id: root

    // The EmojiSearch, null before the first search or without the module.
    property var engine: null
    property bool unavailable: false
    readonly property var model: engine ? engine.model : null
    readonly property bool ready: engine ? engine.ready : false
    readonly property bool missing: engine ? engine.missing : false

    function search(q: string) {
        if (engine === null && !unavailable)
            create();
        if (engine !== null)
            engine.search(q);
    }

    function create() {
        const component = Qt.createComponent(Qt.resolvedUrl("EmojiNative.qml"), Component.PreferSynchronous, root);
        if (component.status !== Component.Ready) {
            unavailable = true;
            console.warn("isla: emoji search is unavailable (Isla.Emoji did not load): " + component.errorString().trim()); // i18n: not text
            component.destroy();
            return;
        }
        engine = component.createObject(root, {
            path: Quickshell.env("ISLA_EMOJI_TEST") || "" // i18n: not text
        });
        // A failed creation stays failed: no retry on every search, each
        // with a component of its own.
        if (engine === null) {
            unavailable = true;
            console.warn("isla: emoji search is unavailable (EmojiNative could not be created)"); // i18n: not text
            component.destroy();
        }
    }
}
