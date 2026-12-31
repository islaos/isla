// The "Notify guests" row of the sheets: envelope, "N people get an email from Google", and its switch.
import QtQuick
import qs.apps.calendar.compose.kit
import qs.services.state
import qs.ui
import "../glyphs.js" as G

Rectangle {
    id: row

    property bool checked: true
    property int count: 0

    implicitHeight: Math.max(48, texts.implicitHeight + 16)
    radius: 14
    color: Theme.fill

    Glyph {
        id: icon

        x: 10
        anchors.verticalCenter: parent.verticalCenter
        text: G.email
        size: 17
        color: Theme.inkDim
    }
    Column {
        id: texts

        anchors.left: icon.right
        anchors.leftMargin: 10
        anchors.right: sw.left
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        spacing: 1

        Text {
            width: parent.width
            text: qsTrId("calendar.notifyRow.notifyGuests")
            font.family: Theme.font
            font.pixelSize: Theme.fs(13)
            font.weight: Font.Bold
            color: Theme.ink
            renderType: Theme.textRendering
        }
        Text {
            width: parent.width
            text: qsTrId("calendar.notifyRow.nPersonSGetS", row.count)
            wrapMode: Text.Wrap
            font.family: Theme.font
            font.pointSize: Theme.pt(11.5)
            color: Theme.inkFaint
            renderType: Theme.textRendering
        }
    }
    Switch {
        id: sw

        anchors.right: parent.right
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        checked: row.checked
        label: qsTrId("calendar.notifyRow.notifyGuests")
        onToggled: value => row.checked = value
    }
    MouseArea {
        anchors.fill: parent
        z: -1
        cursorShape: Qt.PointingHandCursor
        onClicked: row.checked = !row.checked
    }
}
