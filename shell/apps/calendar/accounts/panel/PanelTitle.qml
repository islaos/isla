// The panel's title row: "Calendars and accounts", how many accounts, and the close button in the island.
import QtQuick
import qs.services.state
import qs.ui
import qs.apps.calendar.accounts.parts

Item {
    id: title

    property int count: 0
    property bool closable: false

    signal close

    implicitHeight: 30

    Row {
        x: 4
        anchors.verticalCenter: parent.verticalCenter
        spacing: 8

        Text {
            anchors.baseline: countText.baseline
            text: qsTr("Calendars and accounts")
            font.family: Theme.font
            font.pixelSize: Theme.fs(15)
            font.weight: Font.Bold
            color: Theme.ink
            renderType: Theme.textRendering
        }
        Text {
            id: countText

            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: 1
            text: qsTr("%n account(s)", "", title.count)
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            color: Theme.inkFaint
            renderType: Theme.textRendering
        }
    }
    CircleButton {
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        visible: title.closable
        diameter: 28
        glyphSize: 15
        quiet: true
        glyph: Icons.close
        label: qsTr("Close")
        onClicked: title.close()
    }
}
