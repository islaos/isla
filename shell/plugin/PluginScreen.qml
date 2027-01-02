// What a plugin's views share: a name, a label and whether the island shows them. Use PluginView or PluginWebView.
import QtQuick
import qs.services.plugins.views

QtObject {
    property PluginContext plugin: null
    // "<plugin>/<id>"; the host sets it.
    property string name
    property string label: plugin?.pluginId ?? ""
    // On screen, on some monitor.
    readonly property bool opened: name !== "" && PluginViews.name === name
    // On screen by itself (PluginContext.raise), not by the user's hand.
    readonly property bool raised: opened && PluginViews.raised
    default property list<QtObject> children
}
