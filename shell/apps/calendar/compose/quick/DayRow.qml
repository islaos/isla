// One 28 px row of quick add's day preview: time, colour bar, title, account mark, length; the draft is outlined, a clash is red.
import QtQuick
import qs.services.state
import qs.ui

Rectangle {
    id: row

    property string time
    property color barColor: Theme.accent
    property string title
    property string mark
    property string meta
    property bool draft: false
    property bool hit: false

    implicitHeight: 28
    radius: 9
    color: draft ? Qt.alpha(Theme.accent, 0.12) : "transparent"
    border.width: draft ? 1 : 0
    border.color: Qt.alpha(Theme.accent, 0.45)

    Text {
        id: clock

        x: 8
        width: 50
        anchors.verticalCenter: parent.verticalCenter
        text: row.time
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        font.features: {
            "tnum": 1
        }
        color: Theme.inkFaint
        renderType: Theme.textRendering
    }
    Rectangle {
        id: bar

        x: clock.x + clock.width + 8
        anchors.verticalCenter: parent.verticalCenter
        width: 4
        height: 16
        radius: 2
        color: row.draft ? "transparent" : row.barColor
        border.width: row.draft ? 1.5 : 0
        border.color: row.barColor
    }
    Text {
        anchors.left: bar.right
        anchors.leftMargin: 8
        anchors.right: tail.left
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        text: row.title
        elide: Text.ElideRight
        font.family: Theme.font
        font.pointSize: Theme.pt(12.5)
        font.weight: row.draft ? Font.Bold : Font.Normal
        color: row.hit ? Theme.danger : row.draft ? Theme.ink : Theme.inkDim
        renderType: Theme.textRendering
    }
    Row {
        id: tail

        anchors.right: parent.right
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        spacing: 6

        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            visible: row.mark !== ""
            text: row.mark
            size: 13
            color: Theme.inkFaint
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: row.meta
            font.family: Theme.font
            font.pointSize: Theme.pt(11.5)
            font.weight: row.draft ? Font.Bold : Font.Normal
            color: row.draft ? Theme.ink : Theme.inkFaint
            renderType: Theme.textRendering
        }
    }
}
