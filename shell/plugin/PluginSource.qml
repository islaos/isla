// The base of a plugin's launcher source: query in, results out, activation.
import QtQuick

QtObject {
    property PluginContext plugin: null
    default property list<QtObject> children

    // Up to five { title, sub, glyph, score }; it runs on each keystroke,
    // and again when a property it reads changes. Never block here.
    function search(query) {
        return [];
    }

    // The result chosen, one of search()'s objects.
    function activate(result) {
    }
}
