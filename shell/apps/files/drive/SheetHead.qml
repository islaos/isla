// The head of a Drive sheet: a glyph tile, a bold title and a dim line under it.
import QtQuick
import qs.apps.files.widgets
import qs.services.demo
import qs.services.state
import qs.ui

Item {
    id: head

    property string glyph
    property string title
    property string sub
    property bool danger: false
    property color tint: Theme.ink
    // A path the texts name: demo mode blurs them when it is outside ~/Demo.
    property string about: ""

    width: parent ? parent.width : 0
    implicitHeight: 44

    Rectangle {
        id: tile

        width: 40
        height: 40
        radius: 10
        color: head.danger ? Theme.dangerTint : Theme.fill

        Glyph {
            anchors.centerIn: parent
            text: head.glyph
            size: 21
            color: head.danger ? Theme.danger : head.tint
        }
    }

    Column {
        anchors.left: tile.right
        anchors.leftMargin: 12
        anchors.right: parent.right
        anchors.verticalCenter: tile.verticalCenter
        spacing: 3
        layer.enabled: head.about !== "" && !Demo.reveals(head.about)
        layer.effect: DemoBlur {}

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
            visible: text !== ""
            text: head.sub
            elide: Text.ElideRight
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            color: Theme.inkDim
            renderType: Theme.textRendering
        }
    }
}
