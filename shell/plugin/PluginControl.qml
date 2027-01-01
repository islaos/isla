// The base of a plugin's control: one choice among two to four options, which Isla draws on a Control center page (and in Settings).
import QtQuick

QtObject {
    property PluginContext plugin: null
    // "<plugin>/<id>"; the host sets it.
    property string name
    // The page it sits on; "power" is the only one so far.
    property string page: "power" // i18n: not text
    property string title
    // The line under the options: what the choice does, or why it failed.
    property string hint
    // [{ value, label, glyph }]
    property var options: []
    // The value in place; one that is no option's selects none.
    property string current
    // False while it cannot be changed: the options fade out.
    property bool available: true
    default property list<QtObject> children

    // The option chosen; change `current` once it is in place.
    function pick(value) {
    }
}
