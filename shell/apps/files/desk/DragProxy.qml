// What a Desk drag carries under the pointer: the first file's kind glyph and the count; past the island's edge, a system drag.
import QtQuick
import Quickshell
import qs.apps.files
import qs.services.state
import qs.ui

Rectangle {
    id: proxy

    // The Desk (FilesView): its folder and drag state.
    required property var desk
    readonly property var first: desk.dnd.paths.length ? desk.folder.entries.find(e => e.path === desk.dnd.paths[0]) : undefined
    // The pointer (the chip's hot spot) left the Desk's frame at the sides
    // or the bottom, 6 px short of the island's edge (FilesView insets the
    // frame 10 there; nothing in the gap takes drops). The system drag
    // starts here, so the motion that leaves the island is already its own:
    // the compositor hands the drag to the window under the pointer only on
    // a motion, and a release right after a drag that started at the edge
    // would drop on nothing. The top is the screen's edge: an overshoot
    // there toward the path bar or the shelf stays an internal drag, unless
    // a screen sits right above, where the pointer can go on past it.
    readonly property real edgeInset: 6
    readonly property var output: desk.output
    readonly property bool screenAbove: !!output && Quickshell.screens.some(s => s.y + s.height === output.y && s.x < output.x + output.width && s.x + s.width > output.x)
    readonly property bool pastEdge: x + 14 < edgeInset || x + 14 > desk.width - edgeInset || y + 14 > desk.height - edgeInset || (screenAbove && y + 14 < edgeInset)

    visible: desk.dnd.active && !desk.dnd.outside
    width: 34
    height: 34
    radius: 10
    color: Theme.overlay
    border.width: 1
    border.color: Theme.border
    Drag.active: desk.dnd.active && !desk.dnd.outside
    Drag.keys: ["isla-files"]
    Drag.hotSpot.x: 14
    Drag.hotSpot.y: 14
    onPastEdgeChanged: if (pastEdge)
        desk.dnd.leave()

    SystemDrag {
        dnd: proxy.desk.dnd
        chip: proxy
    }

    Glyph {
        anchors.centerIn: parent
        text: FileIcons.kinds[proxy.first ? proxy.first.kind : "other"] // i18n: not text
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
