pragma ComponentBehavior: Bound

// One row of the VPN card's Pritunl profile list: its glyph and name, and a check (or "Connecting") on the active profile.
import QtQuick
import qs.glances.parts
import qs.services.state
import qs.services.vpn
import qs.ui
import "../words.js" as Words

// 36 tall, radius 16 (concentric in the list box's 22 with its 6 padding).
Rectangle {
    id: row

    required property var modelData
    required property int index
    property bool current: false
    readonly property bool inUse: Vpn.countryId === modelData.id && (Vpn.on || Vpn.state === "connecting")

    signal picked

    height: 36
    radius: 16
    color: current ? Theme.accentTint : mouse.containsMouse ? Theme.fill : "transparent"

    Accessible.role: Accessible.Button
    Accessible.name: !inUse ? modelData.name : Vpn.on ? qsTrId("glances.profileRow.connected").arg(modelData.name) : qsTrId("glances.profileRow.connecting").arg(modelData.name)
    Accessible.onPressAction: row.picked()

    Glyph {
        x: 12
        width: 18
        anchors.verticalCenter: parent.verticalCenter
        size: 16
        color: row.inUse ? Theme.accent : Theme.inkDim
        text: Words.glyph("key") // i18n: not text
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
            text: qsTrId("glances.profileRow.connecting2")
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
