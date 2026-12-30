// The agenda's 32 px day header: "Today · Tuesday, October 6", today's bold part in the accent.
import QtQuick
import qs.services.state
import "../calendar-days.js" as Days

Rectangle {
    id: header

    required property var day
    // The list's minute (AgendaList.now).
    required property date now
    readonly property var head: Days.dayHead(day, now)
    readonly property bool today: Days.sameDay(day, now)

    height: Math.max(32, label.implicitHeight + 12)
    color: Theme.sheet

    Text {
        id: label

        x: 10
        anchors.verticalCenter: parent.verticalCenter
        textFormat: Text.StyledText
        text: "<b><font color=\"" + (header.today ? Theme.accent : Theme.ink) + "\">" + header.head.bold + "</font></b>" + (header.head.rest !== "" ? "&nbsp;" + header.head.rest : "") // i18n: not text
        font.family: Theme.font
        font.pixelSize: Theme.fs(13)
        color: Theme.inkDim
        renderType: Theme.textRendering
    }
}
