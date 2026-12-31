// One row of the VPN card's country list: its glyph and name, and a check (or "Connecting") on the country in use.
import QtQuick
import qs.glances.parts
import qs.services.state
import qs.services.vpn
import qs.ui
import "../words.js" as Words

// 36 tall, radius 16 (concentric in the list box's 22 with its 6 padding).
// `current` is the keyboard's row: the accent tint; the pointer lights a
// fill. The fastest server is the row with id "".
Rectangle {
    id: row

    required property var modelData
    required property int index
    property bool current: false
    // The country on, or the one connecting.
    readonly property bool inUse: Vpn.countryId === modelData.id && (Vpn.on || Vpn.state === "connecting")

    signal picked

    height: 36
    radius: 16
    color: current ? Theme.accentTint : mouse.containsMouse ? Theme.fill : "transparent"

    Accessible.role: Accessible.Button
    Accessible.name: !inUse ? modelData.name : Vpn.on ? qsTrId("glances.countryRow.connected").arg(modelData.name) : qsTrId("glances.countryRow.connecting").arg(modelData.name)
    Accessible.onPressAction: row.picked()

    Glyph {
        x: 12
        width: 18
        anchors.verticalCenter: parent.verticalCenter
        size: 16
        color: row.inUse ? Theme.accent : Theme.inkDim
        text: Words.glyph(row.modelData.id === "" ? "fastest" : "earth") // i18n: not text
    }

    Label {
        x: 40
        width: trail.x - x - 8
        anchors.verticalCenter: parent.verticalCenter
        size: 13.5
        bold: row.inUse
        elide: Text.ElideRight
        text: row.modelData.name
    }

    Item {
        id: trail

        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        width: !row.inUse ? 0 : Vpn.on ? 16 : connecting.implicitWidth
        height: 20
        visible: row.inUse

        Glyph {
            anchors.centerIn: parent
            size: 16
            color: Theme.accent
            text: Theme.glyph.check
            visible: Vpn.on
        }
        Label {
            id: connecting

            anchors.verticalCenter: parent.verticalCenter
            size: 12
            color: Theme.accent
            text: qsTrId("glances.countryRow.connecting2")
            visible: !Vpn.on
        }
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: row.picked()
    }
}
