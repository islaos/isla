// The label of the device chip: the device glyph, its name and the drawer caret.
import QtQuick
import qs.apps.spotify
import qs.apps.spotify.kit
import qs.services.state
import qs.ui

Row {
    id: row

    // The DeviceChip this row labels.
    required property var owner

    x: 7
    anchors.verticalCenter: parent.verticalCenter
    spacing: 6

    Glyph {
        anchors.verticalCenter: parent.verticalCenter
        size: 13
        color: row.owner.inkColor()
        text: row.owner.device === null ? Icons.speakerOff : row.owner.remote ? Icons.castConnected : row.owner.deviceGlyph(row.owner.device.type)
    }
    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: row.owner.device === null ? qsTrId("spotify.deviceLabel.noDevice") : row.owner.remote ? qsTrId("spotify.deviceLabel.playingOn").arg(row.owner.device.name) : row.owner.device.name
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        color: row.owner.inkColor()
        renderType: Theme.textRendering
    }
    Glyph {
        anchors.verticalCenter: parent.verticalCenter
        size: 12
        color: row.owner.remote ? Theme.accent : Theme.inkFaint
        text: Icons.chevronDown
        rotation: row.owner.open ? 180 : 0

        Behavior on rotation {
            NumberAnimation {
                duration: 200
                easing.type: Easing.OutCubic
            }
        }
    }
}
