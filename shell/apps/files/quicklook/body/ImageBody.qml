pragma ComponentBehavior: Bound
// Quick Look's body for images: Isla.Viewer's ViewImage (decoded by the sandboxed player, GIF and WebP animated), fitted into the body.
import QtQuick
import qs.apps.viewer.native
import "../../../viewer/media.js" as Media

// The island never parses the picture: the sandboxed player decodes it at
// its own size (capped) into one frame this item draws. A file the player
// refuses, or a shell without Isla.Viewer, gets the card.
Item {
    id: imageBody

    required property var file
    required property string meta
    // The local file the player reads.
    required property string source
    // Whether an animation plays (Quick Look is open).
    required property bool playing

    readonly property var picture: loader.item
    readonly property bool failed: !ViewerKit.available || picture?.status === "error"
    readonly property real fit: picture && picture.imageWidth > 0 ? Math.min(1, (width - 36) / picture.imageWidth, (height - 36) / picture.imageHeight) : 1

    Loader {
        id: loader

        anchors.fill: parent
        active: ViewerKit.available
        sourceComponent: ViewerKit.image
        onLoaded: item.source = Qt.binding(() => imageBody.source)
    }

    Binding {
        target: imageBody.picture
        when: imageBody.picture !== null
        property: "playing"
        value: imageBody.playing
    }
    Binding {
        target: imageBody.picture
        when: imageBody.picture !== null
        property: "width"
        value: imageBody.picture ? imageBody.picture.imageWidth * imageBody.fit : 0
    }
    Binding {
        target: imageBody.picture
        when: imageBody.picture !== null
        property: "height"
        value: imageBody.picture ? imageBody.picture.imageHeight * imageBody.fit : 0
    }
    Binding {
        target: imageBody.picture
        when: imageBody.picture !== null
        property: "x"
        value: imageBody.picture ? (imageBody.width - imageBody.picture.width) / 2 : 0
    }
    Binding {
        target: imageBody.picture
        when: imageBody.picture !== null
        property: "y"
        value: imageBody.picture ? (imageBody.height - imageBody.picture.height) / 2 : 0
    }

    Loader {
        anchors.fill: parent
        active: imageBody.failed

        sourceComponent: GlyphCard {
            file: imageBody.file
            glyphOnly: true
            meta: imageBody.meta
            note: imageBody.picture ? Media.errorWords(imageBody.picture.error, imageBody.picture.limit, false)[0] : qsTrId("files.imageBody.thisImageCantBeShown")
        }
    }
}
