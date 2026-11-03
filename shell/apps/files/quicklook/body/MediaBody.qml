pragma ComponentBehavior: Bound
// Quick Look's body for video and audio: loads QuickLookMedia.qml by URL so QtMultimedia stays optional.
import QtQuick

// QuickLookMedia.qml is never imported statically: a Quickshell without
// QtMultimedia fails only that load, and the card says so.
Item {
    id: mediaBody

    required property var file
    required property string meta
    // Where the player reads: a file:// or the core's http URL.
    required property string source

    readonly property bool ready: media.status === Loader.Ready

    // The player learned the length, in milliseconds (always > 0).
    signal durationLearned(real ms)

    function toggle() {
        if (media.player)
            media.player.toggle();
    }

    Loader {
        id: media

        // The loaded player, untyped: QuickLookMedia's toggle and duration.
        readonly property var player: item

        anchors.fill: parent
        Component.onCompleted: setSource(Qt.resolvedUrl("QuickLookMedia.qml"), {
            "source": mediaBody.source,
            "audioOnly": mediaBody.file.kind === "audio",
            "entry": mediaBody.file
        })
    }

    Connections {
        target: media.item
        ignoreUnknownSignals: true

        function onDurationChanged() {
            if (media.player.duration > 0)
                mediaBody.durationLearned(media.player.duration);
        }
    }

    Loader {
        anchors.fill: parent
        active: media.status === Loader.Error

        sourceComponent: GlyphCard {
            file: mediaBody.file
            meta: mediaBody.meta
            note: (mediaBody.file.kind === "audio" ? "Audio" : "Video") + " preview needs QtMultimedia"
        }
    }
}
