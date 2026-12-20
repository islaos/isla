pragma ComponentBehavior: Bound

// One captioned list of Wi-Fi rows (Known or Other networks), hidden while empty.
import QtQuick
import Quickshell
import qs.control.network
import qs.control.parts

Column {
    id: list

    required property var group
    required property string title
    required property var networks

    width: parent ? parent.width : 0
    visible: networks.length > 0

    Caption {
        first: false
        text: list.title
    }

    Repeater {
        model: ScriptModel {
            values: list.networks
        }

        delegate: NetworkRow {
            required property var modelData

            net: modelData
            wifi: list.group.actions
            focusKey: list.group.keys.rowFocus(modelData)
            onLeave: dir => list.group.keys.leave(dir)
        }
    }
}
