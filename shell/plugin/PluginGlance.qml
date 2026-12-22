// The base of a plugin's glance: a GlanceDef (row, mini, card, actions) with the plugin's context.
import QtQuick
import qs.glances.kit

GlanceDef {
    // Settings and the helper; the host sets it.
    property PluginContext plugin: null
    // Room for Connections, Timer and the like.
    default property list<QtObject> children

    label: plugin?.pluginId ?? ""
}
