// The waiting room's and the choice's head (mock .cl-w-head): the 44 px tile, title over its line, the count, the bubble's chevron.
import QtQuick
import qs.glances.calendar.widgets
import qs.glances.meeting.live
import qs.services.state
import "../../kit/back-label.js" as BackLabel

// Padding 0 6 0 2, gap 12. Title 15.5 bold, the line 12 dim tabular
// (styled: the overlap in danger). The count column (gap 1, right
// aligned): the number 24 bold accent tabular on a 26 px line and its
// label 11.5 faint, the label above the number from T0 (`labelAbove`).
// In a bubble a bare 28 px chevron_up after the count closes the card;
// opened from the panel (`back`) a chevron_left goes back there.
Item {
    id: head

    property string glyph
    property color tone: Theme.accent
    property string title
    property string sub
    property string count
    property string countLabel
    property bool labelAbove: false
    property bool chevron: false
    property bool back: false

    signal fold

    implicitHeight: 44

    Tile {
        id: tile

        x: 2
        anchors.verticalCenter: parent.verticalCenter
        glyph: head.glyph
        tone: head.tone
    }

    Column {
        x: tile.x + tile.width + 12
        width: (counter.visible ? counter.x : chev.visible ? chev.x : head.width - 6 + 12) - 12 - x
        anchors.verticalCenter: parent.verticalCenter
        spacing: 3

        CalText {
            width: parent.width
            size: 15.5
            bold: true
            elide: Text.ElideRight
            text: head.title
        }
        CalText {
            width: parent.width
            size: 12
            tnum: true
            color: Theme.inkDim
            elide: Text.ElideRight
            textFormat: Text.StyledText
            text: head.sub
        }
    }

    Column {
        id: counter

        x: (chev.visible ? chev.x - 12 : head.width - 6) - width
        anchors.verticalCenter: parent.verticalCenter
        visible: head.count !== ""
        spacing: 1

        CalText {
            anchors.right: parent.right
            visible: head.labelAbove
            size: 11.5
            color: Theme.inkFaint
            text: head.countLabel
        }
        CalText {
            anchors.right: parent.right
            height: Math.max(26, implicitHeight)
            verticalAlignment: Text.AlignVCenter
            size: 24
            bold: true
            tnum: true
            color: Theme.accent
            text: head.count
        }
        CalText {
            anchors.right: parent.right
            visible: !head.labelAbove
            size: 11.5
            color: Theme.inkFaint
            text: head.countLabel
        }
    }

    IconButton {
        id: chev

        x: head.width - 6 - width
        anchors.verticalCenter: parent.verticalCenter
        visible: head.chevron || head.back
        size: "sm"
        bare: true
        dim: true
        // nf-md-chevron_left, or chevron_up
        glyph: head.back ? String.fromCodePoint(0xF0141) : CalGlyph.chevronUp
        label: head.back ? BackLabel.of(head) : qsTrId("glances.roomHead.collapseIntoBubble")
        onClicked: head.fold()
    }
}
