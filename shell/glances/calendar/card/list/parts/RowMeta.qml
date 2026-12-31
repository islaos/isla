// The meta of an Agenda row: the countdown, the invite and overlap tags, and the place or link glyph.
import QtQuick
import qs.glances.calendar.widgets
import qs.services.state
import qs.ui
import "../../../widgets/fmt.js" as Fmt

// 12 px, gap 6; `item` is the model's row and `glyph` the one that
// stands for the event when no tag says why the row matters.
Row {
    id: meta

    property var item
    property string glyph: ""

    visible: item.lead !== null || item.invite || item.pairHead || glyph !== ""
    spacing: 6

    CalText {
        anchors.verticalCenter: parent.verticalCenter
        visible: meta.item.lead !== null
        size: 12
        bold: true
        tnum: true
        color: Theme.accent
        text: meta.item.lead !== null ? Fmt.rel(meta.item.lead) : ""
    }
    Tag {
        anchors.verticalCenter: parent.verticalCenter
        visible: meta.item.invite
        text: qsTrId("glances.rowMeta.invite")
    }
    Tag {
        anchors.verticalCenter: parent.verticalCenter
        visible: meta.item.pairHead
        text: qsTrId("glances.rowMeta.overlap")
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
