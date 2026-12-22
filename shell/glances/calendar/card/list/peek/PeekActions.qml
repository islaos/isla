// The actions of an open Agenda row: Join, Copy link and Details.
import QtQuick
import QtQuick.Layouts
import qs.glances.calendar.widgets
import qs.services.calendar
import "../../../widgets/fmt.js" as Fmt

// 28 px buttons; Join only for a meeting with a link, accent from T-10.
Item {
    id: root

    property var event
    property bool soon: false

    implicitHeight: actions.implicitHeight + 2

    RowLayout {
        id: actions

        y: 2
        width: parent.width
        spacing: 6

        CalButton {
            visible: Fmt.isMeet(root.event)
            size: "sm"
            look: root.soon ? "accent" : ""
            glyph: CalGlyph.video
            text: qsTr("Join")
            onClicked: Calendar.join(root.event.id)
        }
        CalButton {
            visible: Fmt.isMeet(root.event)
            size: "sm"
            glyph: CalGlyph.copy
            text: qsTr("Copy link")
            onClicked: Calendar.copyLink(root.event.id)
        }
        Item {
            Layout.fillWidth: true
        }
        // Padding 0 8 0 10 in the mock: 9 on each side here.
        CalButton {
            size: "sm"
            look: "ghost"
            pad: 9
            text: qsTr("Details")
            tail: CalGlyph.chevronRight
            onClicked: Calendar.openEvent(root.event.id)
        }
    }
}
