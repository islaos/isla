// The form's Google Meet row: video glyph, "Add Google Meet" and what saving does to the link, and its switch.
import QtQuick
import qs.apps.calendar.compose.kit
import qs.services.state
import qs.ui
import "../glyphs.js" as G
import "../../detail/lib/detail-text.js" as Copy

Item {
    id: row

    property bool checked: false
    // The event's link when editing one that has it.
    property string existing

    signal toggled(bool value)

    implicitHeight: Math.max(40, texts.implicitHeight + 8)

    Glyph {
        id: icon

        width: 22
        anchors.verticalCenter: parent.verticalCenter
        text: G.videoOutline
        size: 17
        color: row.checked ? Theme.accent : Theme.inkDim
    }
    Column {
        id: texts

        anchors.left: icon.right
        anchors.leftMargin: 8
        anchors.right: sw.left
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        spacing: 1

        Text {
            width: parent.width
            text: qsTrId("calendar.meetRow.addGoogleMeet")
            elide: Text.ElideRight
            font.family: Theme.font
            font.pixelSize: Theme.fs(13)
            font.weight: Font.Bold
            color: Theme.ink
            renderType: Theme.textRendering
        }
        Text {
            width: parent.width
            text: row.checked ? (row.existing ? Copy.meetLabel(row.existing) : qsTrId("calendar.meetRow.theLinkIsCreatedOn")) : row.existing ? qsTrId("calendar.meetRow.theLinkIsRemovedOn") : qsTrId("calendar.meetRow.noVideoCall")
            elide: Text.ElideRight
            font.family: Theme.font
            font.pointSize: Theme.pt(11.5)
            color: row.checked ? Theme.accent : Theme.inkFaint
            renderType: Theme.textRendering
        }
    }
    Switch {
        id: sw

        anchors.right: parent.right
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        checked: row.checked
        label: qsTrId("calendar.meetRow.addGoogleMeet")
        onToggled: value => row.toggled(value)
    }
    MouseArea {
        anchors.fill: parent
        z: -1
        cursorShape: Qt.PointingHandCursor
        onClicked: row.toggled(!row.checked)
    }
}
