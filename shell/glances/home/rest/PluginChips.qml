// The plugins' chips in the resting pill (PluginGlance.rest), then the gap before what follows them.
import QtQuick
import Quickshell
import qs.services.plugins.registry

Row {
    id: chips

    property int gap: 0
    readonly property var resting: PluginRegistry.glances.filter(g => g.rest !== null && g.resting && g.available)

    anchors.verticalCenter: parent ? parent.verticalCenter : undefined
    visible: resting.length > 0
    spacing: 8
    rightPadding: gap

    Repeater {
        model: ScriptModel {
            values: chips.resting
        }

        Loader {
            required property var modelData

            anchors.verticalCenter: parent?.verticalCenter
            sourceComponent: modelData.rest
        }
    }
}
