// A conversation's senders, then its message count, faint.
import QtQuick
import qs.services.state
import "../mail-format.js" as F

Row {
    id: who

    // The conversation.
    required property var t
    property bool wide: false
    readonly property bool unread: !!t.unread

    spacing: 5

    Text {
        id: names

        width: Math.min(implicitWidth, who.width - (count.visible ? count.implicitWidth + who.spacing : 0))
        text: F.people(who.t.people)
        textFormat: Text.PlainText
        elide: Text.ElideRight
        font.family: Theme.font
        font.pixelSize: Theme.fs(13.5)
        font.weight: who.unread ? Font.Bold : Font.Normal
        color: who.unread ? Theme.ink : Theme.inkDim
        renderType: Theme.textRendering
    }
    Text {
        id: count

        anchors.baseline: names.baseline
        visible: who.t.count > 1
        text: String(who.t.count)
        textFormat: Text.PlainText
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        color: Theme.inkFaint
        renderType: Theme.textRendering
    }
}
