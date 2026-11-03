pragma ComponentBehavior: Bound
// Quick Look's body for images: stills decoded to fit, GIF and WebP animated.
import QtQuick

Item {
    id: imageBody

    required property var file
    required property string meta
    // Where the picture is read: a file:// or the core's http URL.
    required property string source
    // Whether an animation plays (Quick Look is open).
    required property bool playing

    readonly property bool animated: file.mime === "image/gif" || file.mime === "image/webp"
    readonly property Image shown: animated ? animatedImage : stillImage
    readonly property real fit: shown.implicitWidth > 0 ? Math.min(1, (width - 36) / shown.implicitWidth, (height - 36) / shown.implicitHeight) : 1

    Image {
        id: stillImage

        anchors.centerIn: parent
        width: implicitWidth * imageBody.fit
        height: implicitHeight * imageBody.fit
        visible: !imageBody.animated
        source: imageBody.animated ? "" : imageBody.source
        // Decoded at most twice the box, so a camera photo never
        // sits in memory at full size.
        sourceSize: Qt.size(Math.max(1, Math.round(imageBody.width * 2)), Math.max(1, Math.round(imageBody.height * 2)))
        fillMode: Image.PreserveAspectFit
        asynchronous: true
        autoTransform: true
        smooth: true
        mipmap: true
    }

    AnimatedImage {
        id: animatedImage

        anchors.centerIn: parent
        width: implicitWidth * imageBody.fit
        height: implicitHeight * imageBody.fit
        visible: imageBody.animated
        source: imageBody.animated ? imageBody.source : ""
        fillMode: Image.PreserveAspectFit
        asynchronous: true
        smooth: true
        playing: imageBody.playing
    }

    Loader {
        anchors.fill: parent
        active: imageBody.shown.status === Image.Error

        sourceComponent: GlyphCard {
            file: imageBody.file
            meta: imageBody.meta
            note: "This image can't be shown"
        }
    }
}
