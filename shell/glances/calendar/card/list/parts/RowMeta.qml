// The meta of an Agenda row: the countdown, the invite and overlap tags, and the place or link glyph.
import QtQuick
import qs.glances.calendar.widgets
import qs.services.state
import qs.ui

// 12 px, gap 6; `item` is the model's row and `glyph` the one that
// stands for the event when no tag says why the row matters.
Row {
    id: meta

    property var item
    property string glyph: ""

    visible: item.rel !== "" || item.invite || item.pairHead || glyph !== ""
    spacing: 6

    CalText {
        anchors.verticalCenter: parent.verticalCenter
        visible: meta.item.rel !== ""
        size: 12
        bold: true
        tnum: true
        color: Theme.accent
        text: meta.item.rel
    }
    Tag {
        anchors.verticalCenter: parent.verticalCenter
        visible: meta.item.invite
        text: "invite"
    }
    Tag {
        anchors.verticalCenter: parent.verticalCenter
        visible: meta.item.pairHead
        text: "overlap"
        tone: Theme.danger
        lineAlpha: 0.4
    }
    Glyph {
        anchors.verticalCenter: parent.verticalCenter
        visible: meta.glyph !== ""
        size: 14
        color: Theme.inkDim
        text: meta.glyph
    }
}
