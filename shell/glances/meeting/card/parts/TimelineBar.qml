pragma ComponentBehavior: Bound

// One meeting's bar on the choice timeline: its colour, or an invite's outline, with the title's nick.
import QtQuick
import qs.glances.calendar.widgets
import qs.services.state
import "../../../calendar/widgets/fmt.js" as Fmt

Rectangle {
    id: bar

    property var event: null
    readonly property bool invite: event !== null && event.invite === true
    readonly property color tone: event ? event.color : Theme.accent

    height: 16
    radius: 8
    color: invite ? Theme.mix(Theme.sheet, tone, 0.18) : tone
    border.width: invite ? 1.5 : 0
    border.color: tone
    clip: true

    CalText {
        x: 7
        width: parent.width - 14
        anchors.verticalCenter: parent.verticalCenter
        size: 10.5
        bold: true
        elide: Text.ElideRight
        // The island's own surface reads on a calendar-coloured bar in both themes.
        color: bar.invite ? bar.tone : Theme.sheet
        text: bar.event ? Fmt.nick(bar.event.title) : ""
    }
}
