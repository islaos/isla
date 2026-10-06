// A glance card's head: a badge (glyph disc or artwork), the title and a dim line, the fold chevron or a faint note.
import QtQuick
import qs.services.state
import qs.ui

// 48 tall, padding 0 4, 12 between parts (mock .x-head). The badge is a
// 40 px accent tinted disc with `glyph`, or `art` (40, r10) when set. The
// trail is the fold chevron (28 px disc, emits fold()) unless `note` is set.
Item {
    id: head

    property string glyph
    property string art: ""
    property bool useArt: false
    property string title
    property string sub
    property string note: ""

    signal fold

    width: parent ? parent.width : 0
    implicitHeight: 48

    Rectangle {
        id: badge

        x: 4
        anchors.verticalCenter: parent.verticalCenter
        width: 40
        height: 40
        radius: 20
        color: Theme.accentTint
        visible: !head.useArt

        Glyph {
            anchors.centerIn: parent
            size: 19
            text: head.glyph
            color: Theme.accent
        }
    }

    Artwork {
        x: 4
        anchors.verticalCenter: parent.verticalCenter
        size: 40
        radius: 10
        source: head.art
        visible: head.useArt
    }

    Column {
        x: 56
        anchors.verticalCenter: parent.verticalCenter
        width: trail.x - x - 12
        spacing: 2

        Label {
            width: parent.width
            size: 16
            bold: true
            elide: Text.ElideRight
            text: head.title
        }
        Label {
            width: parent.width
            size: 12.5
            color: Theme.inkDim
            elide: Text.ElideRight
            text: head.sub
            visible: text !== ""
        }
    }

    Item {
        id: trail

        anchors.right: parent.right
        anchors.rightMargin: 4
        anchors.verticalCenter: parent.verticalCenter
        width: head.note !== "" ? note.implicitWidth : 28
        height: 28

        Label {
            id: note

            anchors.verticalCenter: parent.verticalCenter
            size: 12
            color: Theme.inkFaint
            text: head.note
            visible: head.note !== ""
        }

        CircleButton {
            anchors.fill: parent
            visible: head.note === ""
            diameter: 28
            glyphSize: 16
            dim: true
            label: "Fechar"
            glyph: String.fromCodePoint(0xF0143)
            onClicked: head.fold()

            Rectangle {
                anchors.fill: parent
                radius: 14
                color: Theme.fill
                z: -1
            }
        }
    }
}
