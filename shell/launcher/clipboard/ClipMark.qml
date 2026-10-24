// A clipboard row's mark: the kind's glyph (text, link), a colour's swatch, or an image's preview decoded at the row's size.
import QtQuick
import Quickshell.Widgets
import qs.services.clipboard
import qs.services.state
import qs.ui

// HANDOFF slice 11: a 20 px glyph in the 24 px slot (`text`, `link`), a 24
// px colour swatch radius 8, or a 40 x 28 image preview radius 6 with a
// 1 px `line` ring. The preview file is decoded by Clipboard once the row
// exists, then loaded off the GUI thread at its drawn size; the image
// glyph holds its place until then.
Item {
    id: mark

    required property var item
    readonly property bool image: item.kind === "image"

    implicitWidth: image ? 40 : 24
    implicitHeight: image ? 28 : 24

    Component.onCompleted: Clipboard.decode(item)

    Glyph {
        anchors.centerIn: parent
        visible: mark.item.kind !== "colour" && !(mark.image && preview.status === Image.Ready)
        size: 20
        color: Theme.ink
        text: mark.item.kind === "link" ? Theme.glyph.link : mark.image ? Theme.glyph.image : Theme.glyph.text
    }

    Rectangle {
        anchors.fill: parent
        visible: mark.item.kind === "colour"
        radius: 8
        color: mark.item.kind === "colour" ? mark.item.swatch : "transparent"
        border.width: 1
        border.color: Theme.line
    }

    ClippingRectangle {
        anchors.fill: parent
        visible: mark.image && preview.status === Image.Ready
        radius: 6
        color: "transparent"
        border.width: 1
        border.color: Theme.line

        Image {
            id: preview

            anchors.fill: parent
            source: mark.image ? Clipboard.previewUrl(mark.item) : ""
            sourceSize.width: 40 * Theme.ui
            sourceSize.height: 28 * Theme.ui
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: false
        }
    }
}
