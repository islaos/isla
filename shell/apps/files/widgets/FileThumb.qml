// A file's picture: the core's thumbnail when there is one, else its kind glyph on a tile.
import QtQuick
import QtQuick.Effects
import qs.apps.files
import qs.services.state

// A file's picture: its thumbnail (rounded, cropped to fill) when the core
// has one, else the kind's glyph on a faint tile. `size` asks the core for
// `large` (256 px) or `x-large` (512 px) thumbnails.
Item {
    id: thumb

    property var entry: null
    property string size: "large"
    property real radius: 8
    // Glyph only, for dense rows (no thumbnail request).
    property bool glyphOnly: false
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
        font.pixelSize: Math.round(Math.min(thumb.width, thumb.height) * (thumb.tile ? 0.46 : 0.9))
        renderType: Theme.textRendering
    }

    Image {
        id: image

        anchors.fill: parent
        source: thumb.source !== "" ? "file://" + thumb.source : ""
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: true
        smooth: true
        mipmap: true
        visible: false
        sourceSize.width: thumb.size === "x-large" ? 512 : 256
    }

    MultiEffect {
        anchors.fill: parent
        source: image
        visible: thumb.hasImage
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
            anchors.fill: parent
            radius: thumb.radius
            antialiasing: true
        }
    }
}
