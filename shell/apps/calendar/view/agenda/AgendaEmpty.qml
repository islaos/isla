// The agenda with nothing in the next seven days.
import QtQuick
import qs.apps.calendar.view.kit
import "../kit/glyphs.js" as G

EmptyState {
    id: empty

    required property var view

    big: true
    glyph: G.calBlank
    title: "Nothing coming up"
    text: "Your next 7 days are free. Press N to add an event."
    action: "New event"
    actionGlyph: G.plus
    onActivated: empty.view.compose("quick")
}
