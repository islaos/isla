// The agenda with nothing in the next seven days.
import QtQuick
import qs.apps.calendar.view.kit
import "../kit/glyphs.js" as G

EmptyState {
    id: empty

    required property var view

    big: true
    glyph: G.calBlank
    title: qsTrId("calendar.agendaEmpty.nothingComingUp")
    text: qsTrId("calendar.agendaEmpty.yourNext7DaysAre")
    action: qsTrId("calendar.agendaEmpty.newEvent")
    actionGlyph: G.plus
    onActivated: empty.view.compose("quick")
}
