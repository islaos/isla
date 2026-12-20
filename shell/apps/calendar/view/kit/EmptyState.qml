// A centred empty state: a 44 px glyph tile, a bold line, a faint paragraph and an optional neutral button.
import QtQuick
import qs.services.state
import qs.ui

Item {
    id: empty

    property string glyph
    property string title
    property string text
    property string action
    property string actionGlyph
    property bool big: false

    signal activated

    Column {
        anchors.centerIn: parent
        width: Math.min(parent.width - 48, 300)
        spacing: empty.big ? 8 : 6

        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 44
            height: 48
            color: "transparent"

            Rectangle {
                width: 44
                height: 44
                radius: 14
                color: Theme.fill

                Glyph {
                    anchors.centerIn: parent
                    text: empty.glyph
                    size: 21
                    color: Theme.inkDim
                }
            }
        }
        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: empty.title
            font.family: Theme.font
            font.pixelSize: Theme.fs(14)
            font.weight: Font.Bold
            color: Theme.ink
            renderType: Theme.textRendering
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.min(parent.width, 250)
            visible: empty.text !== ""
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            lineHeight: 18
            lineHeightMode: Text.FixedHeight
            text: empty.text
            font.family: Theme.font
            font.pointSize: Theme.pt(12.5)
            color: Theme.inkFaint
            renderType: Theme.textRendering
        }
        Item {
            width: 1
            height: 8
            visible: empty.action !== ""
        }
        PillButton {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: empty.action !== ""
            small: true
            bold: true
            text: empty.action
            glyph: empty.actionGlyph
            onClicked: empty.activated()
        }
    }
}
