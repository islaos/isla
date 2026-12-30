// A file's picture: the core's thumbnail when there is one, else its kind glyph on a tile.
import QtQuick
import qs.apps.files
import qs.services.demo
import qs.services.state

// A file's picture: its thumbnail (rounded, cropped to fill or `whole`) when the core
// has one, else the kind's glyph on a faint tile. `size` asks the core for
// `large` (256 px) or `x-large` (512 px) thumbnails. In demo mode a
// thumbnail outside ~/Demo is blurred; the kind glyph tells nothing.
Item {
    id: thumb

    property var entry: null
    property string size: "large"
    property real radius: 8
    // Glyph only, for dense rows (no thumbnail request).
    property bool glyphOnly: false
    // The whole picture inside the box instead of cropped to fill it.
    property bool whole: false
    // The kind glyph's size.
    property real glyphSize: Math.min(width, height) * (tile ? 0.46 : 0.9)
    // Fills the tile behind the glyph; off for list rows.
    property bool tile: true

    // Reads `Files.thumbRevision` so it re-evaluates when a thumbnail arrives.
    readonly property string source: {
        if (glyphOnly)
            return "";
        Files.thumbRevision;
        return Files.thumbFor(entry, size);
    }
    readonly property bool hasImage: image.status === Image.Ready
    readonly property bool veiled: !Demo.reveals(entry ? entry.origin || entry.path : "")

    Rectangle {
        anchors.fill: parent
        radius: thumb.radius
        color: Theme.fill
        visible: thumb.tile && !thumb.hasImage
    }

    Text {
        anchors.centerIn: parent
        visible: !thumb.hasImage
        text: FileIcons.kind(thumb.entry)
        color: FileIcons.tint(thumb.entry)
        font.family: Theme.iconFont
        font.pixelSize: Math.round(thumb.glyphSize)
        renderType: Theme.textRendering
    }

    Image {
        id: image

        anchors.fill: parent
        source: thumb.source !== "" ? "file://" + thumb.source : ""
        fillMode: thumb.whole ? Image.PreserveAspectFit : Image.PreserveAspectCrop
        asynchronous: true
        cache: true
        smooth: true
        mipmap: true
        visible: false
        sourceSize.width: thumb.size === "x-large" ? 512 : 256
    }

    // The rounded thumbnail; DemoBlur blurs it only while veiled, inside
    // the mask so the corners stay.
    DemoBlur {
        anchors.fill: parent
        source: image
        visible: thumb.hasImage
        blurEnabled: thumb.veiled
        autoPaddingEnabled: false
        maskEnabled: true
        maskSource: mask
        maskThresholdMin: 0.5
        maskSpreadAtMin: 1
    }

    Item {
        id: mask

        anchors.fill: parent
        layer.enabled: true
        // At the screen's pixels, so the corners stay sharp under the
        // island's scale (Theme.ui).
        layer.textureSize: Qt.size(Math.ceil(width * Theme.ui * Screen.devicePixelRatio), Math.ceil(height * Theme.ui * Screen.devicePixelRatio))
        visible: false

        Rectangle {
            anchors.centerIn: parent
            width: thumb.whole ? image.paintedWidth : parent.width
            height: thumb.whole ? image.paintedHeight : parent.height
            radius: thumb.radius
            antialiasing: true
        }
    }
}
