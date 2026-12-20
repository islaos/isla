// The picker tile with no picture: the kind's glyph with the name under it.
import QtQuick
import qs.apps.files
import qs.apps.files.widgets
import qs.services.demo
import qs.services.state
import qs.ui

Rectangle {
    id: root

    required property var entry
    required property real factor
    required property bool hovered

    color: root.hovered ? Theme.fillHover : Theme.fill

    Glyph {
        anchors.horizontalCenter: parent.horizontalCenter
        y: Math.round(parent.height * 0.18)
        text: root.entry.dir ? FileIcons.kinds.folder : FileIcons.kind(root.entry)
        color: FileIcons.tint(root.entry)
        size: Math.round(parent.height * 0.34)
    }

    Text {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: Math.round(8 * root.factor)
        horizontalAlignment: Text.AlignHCenter
        text: root.entry.name
        wrapMode: Text.WrapAnywhere
        maximumLineCount: 2
        elide: Text.ElideRight
        font.family: Theme.font
        font.pixelSize: Theme.fs(Math.round(11.5 * root.factor))
        color: Theme.inkDim
        renderType: Theme.textRendering
        // Demo mode: names outside ~/Demo (FileThumb blurs pictures).
        layer.enabled: !Demo.reveals(root.entry.path)
        layer.effect: DemoBlur {}
    }
}
