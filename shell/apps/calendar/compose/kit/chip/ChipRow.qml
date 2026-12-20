// A chip's content row: glyph, colour dot, label, account mark, tag and tail glyph.
import QtQuick
import QtQuick.Shapes
import qs.services.state
import qs.ui
import qs.ui.motion

Row {
    id: row

    required property var host

    anchors.centerIn: parent
    spacing: 6

    Glyph {
        anchors.verticalCenter: parent.verticalCenter
        visible: row.host.glyph !== ""
        text: row.host.glyph
        size: row.host.size >= 28 ? 15 : 14
        color: row.host.glyphColor
    }
    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        visible: row.host.dot.a > 0
        width: 8
        height: 8
        radius: 4
        color: row.host.dot
    }
    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: row.host.text
        font.family: Theme.font
        font.pointSize: Theme.pt(row.host.fontSize)
        font.weight: row.host.on || row.host.bold ? Font.Bold : Font.Normal
        font.features: row.host.numeric ? {
            "tnum": 1
        } : ({})
        color: row.host.inkColor
        renderType: Theme.textRendering
    }
    Glyph {
        anchors.verticalCenter: parent.verticalCenter
        visible: row.host.mark !== ""
        text: row.host.mark
        size: 13
        color: row.host.on ? row.host.inkColor : Theme.inkFaint
    }
    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        visible: row.host.tag !== ""
        width: tagText.implicitWidth + 10
        height: 15
        radius: 6
        color: Theme.fillHover

        Text {
            id: tagText

            anchors.centerIn: parent
            text: row.host.tag
            font.family: Theme.font
            font.pixelSize: Theme.fs(10)
            font.weight: Font.Bold
            color: Theme.inkDim
            renderType: Theme.textRendering
        }
    }
    Glyph {
        anchors.verticalCenter: parent.verticalCenter
        visible: row.host.tail !== ""
        text: row.host.tail
        size: 14
        color: Theme.inkFaint
    }
}
