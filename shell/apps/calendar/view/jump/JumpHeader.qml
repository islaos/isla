// The jump popover's head: the shown month and the previous and next buttons.
import QtQuick
import qs.apps.calendar.view.kit
import qs.services.state
import qs.ui
import "../calendar-days.js" as Days
import "../kit/glyphs.js" as G

Row {
    id: header

    required property var host

    width: parent.width
    height: 28

    Text {
        width: parent.width - 56
        leftPadding: 4
        anchors.verticalCenter: parent.verticalCenter
        text: Days.monthTitle(header.host.shown)
        font.family: Theme.font
        font.pointSize: Theme.pt(13.5)
        font.weight: Font.Bold
        color: Theme.ink
        renderType: Theme.textRendering
    }
    CircleButton {
        diameter: 28
        quiet: true
        glyph: G.chevronLeft
        glyphSize: 15
        label: qsTrId("calendar.jumpHeader.previousMonth")
        onClicked: header.host.shown = Days.monthStart(header.host.shown, -1)
    }
    CircleButton {
        diameter: 28
        quiet: true
        glyph: G.chevronRight
        glyphSize: 15
        label: qsTrId("calendar.jumpHeader.nextMonth")
        onClicked: header.host.shown = Days.monthStart(header.host.shown, 1)
    }
}
