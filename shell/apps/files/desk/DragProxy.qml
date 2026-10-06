// What a Desk drag carries under the pointer: the first file's kind glyph and the count.
import QtQuick
import qs.apps.files
import qs.services.state
import qs.ui

Rectangle {
    id: proxy

    // The Desk (FilesView): its folder and drag state.
    required property var desk
    readonly property var first: desk.dnd.paths.length ? desk.folder.entries.find(e => e.path === desk.dnd.paths[0]) : undefined

    visible: desk.dnd.active
    width: 34
    height: 34
    radius: 10
    color: Qt.tint(Theme.pill, Qt.alpha(Theme.ink, 0.16))
    border.width: 1
    border.color: Qt.alpha(Theme.ink, 0.2)
    Drag.active: desk.dnd.active
    Drag.keys: ["isla-files"]
    Drag.hotSpot.x: 14
    Drag.hotSpot.y: 14

    Glyph {
        anchors.centerIn: parent
        text: FileIcons.kinds[proxy.first ? proxy.first.kind : "other"]
        size: 18
        color: Theme.ink
    }

    Rectangle {
        x: parent.width - 10
        y: -8
        width: Math.max(height, countText.implicitWidth + 8)
        height: 18
        radius: 9
        color: Theme.accent

        Text {
            id: countText

            anchors.centerIn: parent
            text: proxy.desk.dnd.paths.length
            font.family: Theme.font
            font.pixelSize: Theme.fs(11)
            font.weight: Font.Bold
            color: Theme.inkOnAccent
            renderType: Theme.textRendering
        }
    }
}
