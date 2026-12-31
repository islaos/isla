pragma ComponentBehavior: Bound
// Quick Look's body for video: QuickLookMedia (the sandboxed player's frames), or the glyph card for audio and when Isla.Viewer is missing.
import QtQuick
import qs.apps.viewer.native

// Video only: the sandboxed Watch player needs a video track, so audio
// files get the card (Isla Viewer's audio is later work), and a shell
// whose Isla.Viewer did not load says so on the card too, never decoding
// in the island.
Item {
    id: mediaBody

    required property var file
    required property string meta
    // The local file the player reads.
    required property string source

    readonly property bool audio: file.kind === "audio"
    readonly property bool playable: !audio && ViewerKit.available
    // The loaded player, untyped: it is loaded by URL, so qmllint cannot know it.
    readonly property var player: media.item
    readonly property bool ready: playable && player !== null && player.ready

    // The player learned the length, in milliseconds (always > 0).
    signal durationLearned(real ms)

    function toggle() {
        if (player)
            player.toggle();
    }

    Loader {
        id: media

        anchors.fill: parent
        active: mediaBody.playable
        source: "QuickLookMedia.qml"
        onLoaded: item.source = Qt.binding(() => mediaBody.source)
    }

    Connections {
        target: media.item
        ignoreUnknownSignals: true

        function onDurationChanged() {
            if (mediaBody.player.duration > 0)
                mediaBody.durationLearned(mediaBody.player.duration);
        }
    }

    Loader {
        anchors.fill: parent
        active: !mediaBody.playable

        sourceComponent: GlyphCard {
            file: mediaBody.file
            meta: mediaBody.meta
            note: mediaBody.audio ? qsTrId("files.mediaBody.audioCantBePreviewedYet") : qsTrId("files.mediaBody.videoPreviewNeedsIslaViewers")
        }
    }
}
