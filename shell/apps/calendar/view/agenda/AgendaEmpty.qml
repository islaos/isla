// The agenda with nothing in the next seven days.
import QtQuick
import qs.apps.calendar.view.kit
import "../kit/glyphs.js" as G

EmptyState {
    id: empty

    required property var view

    big: true
    glyph: G.calBlank
    title: qsTr("Nothing coming up")
    text: qsTr("Your next 7 days are free. Press N to add an event.")
    action: qsTr("New event")
    actionGlyph: G.plus
    onActivated: empty.view.compose("quick")
}
