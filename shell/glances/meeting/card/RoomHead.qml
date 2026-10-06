// The waiting room's and the choice's head: a 44 px tile, title over its line, the count over its label, the fold chevron.
import QtQuick
import qs.glances.call.parts
import qs.services.state
import qs.ui

// Mock .x-ps-head: padding 0 6 0 2, gap 12. The tile 44, radius 14, the
// glyph 22 in `tone` pulled toward ink, on `tone` at 22% over the sheet.
// Title 15.5 bold (16 here), line 12.5 dim (13). Count 19 bold accent
// (danger when `late`), tabular, over its label 11.5 faint (12);
// `blinking` dims it to 0.45 and back every 1.2 s (T0).
Item {
    id: head

    property string glyph
    property color tone: Theme.accent
    property real tint: 0.22
    property string title
    property string sub
    property string count
    property string countLabel
    property bool late: false
    property bool blinking: false
    property real blink: 1

    signal fold

    implicitHeight: 44

    SequentialAnimation on blink {
        running: head.blinking && head.visible && !Theme.reducedMotion
        loops: Animation.Infinite

        NumberAnimation {
            to: 0.45
            duration: 600
            easing.type: Easing.InOutSine
        }
        NumberAnimation {
            to: 1
            duration: 600
            easing.type: Easing.InOutSine
        }
    }

    Rectangle {
        id: tile

        x: 2
        width: 44
        height: 44
        radius: 14
        color: Theme.mix(Theme.sheet, head.tone, head.tint)

        Glyph {
            anchors.centerIn: parent
            size: 22
            color: Theme.mix(head.tone, Theme.ink, 0.4)
            text: head.glyph
        }
    }

    Column {
        x: tile.x + tile.width + 12
        width: counter.x - 12 - x
        anchors.verticalCenter: parent.verticalCenter
        spacing: 3

        Text {
            width: parent.width
            text: head.title
            elide: Text.ElideRight
            font.family: Theme.font
            font.pixelSize: Theme.fs(16)
            font.weight: Font.Bold
            color: Theme.ink
            renderType: Theme.textRendering
        }
        Text {
            width: parent.width
            text: head.sub
            elide: Text.ElideRight
            font.family: Theme.font
            font.pixelSize: Theme.fs(13)
            color: Theme.inkDim
            renderType: Theme.textRendering
        }
    }

    Column {
        id: counter

        x: chevron.x - 12 - width
        anchors.verticalCenter: parent.verticalCenter
        spacing: 1

        Text {
            anchors.right: parent.right
            text: head.count
            opacity: head.blinking ? head.blink : 1
            font.family: Theme.font
            font.pixelSize: Theme.fs(19)
            font.weight: Font.Bold
            font.features: {
                "tnum": 1
            }
            color: head.late ? Theme.danger : Theme.accent
            renderType: Theme.textRendering
        }
        Text {
            anchors.right: parent.right
            text: head.countLabel
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            color: Theme.inkFaint
            renderType: Theme.textRendering
        }
    }

    FoldButton {
        id: chevron

        x: parent.width - 6 - width
        anchors.verticalCenter: parent.verticalCenter
        onClicked: head.fold()
    }
}
