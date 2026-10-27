// Isla Viewer's video in the well: one ViewVideo for the current entry only, fitted 12 in from the well with rounded corners, a click playing or pausing it, and the place it was left resumed within the hour.
import QtQuick
import qs.apps.viewer
import qs.apps.viewer.native
import qs.apps.viewer.parts
import qs.services.state

// The item fills the box 12 in from the well and keeps that size (the
// player's box is the item's size at its start, and the video is drawn
// fitted inside it), so Ready never restarts it. The ring rounds the
// frame's own rect, from the video's size. `playback` holds what the
// transport sets (playing, volume, muted, loop, speed). Leaving a video
// remembers where it was (Viewer.resumeAt); opened again within an hour
// it starts there, unless it was near its end.
Item {
    id: stage

    required property var playback
    readonly property var video: loader.item

    readonly property real frameScale: video && video.videoWidth > 0 ? Math.min(width / video.videoWidth, height / video.videoHeight) : 0

    Loader {
        id: loader

        anchors.fill: parent
        active: ViewerKit.ok && Viewer.video && Viewer.screen !== ""
        sourceComponent: ViewerKit.video
        // The entry, not Viewer.path: it changes with Viewer.video, as one.
        onLoaded: item.source = Qt.binding(() => Viewer.video ? Viewer.entry.path : "")
        onItemChanged: if (item === null)
            stage.leave()
    }

    Binding {
        target: stage.video
        when: stage.video !== null
        property: "playing"
        value: stage.playback.playing && Viewer.screen !== ""
    }
    Binding {
        target: stage.video
        when: stage.video !== null
        property: "volume"
        value: stage.playback.volume
    }
    Binding {
        target: stage.video
        when: stage.video !== null
        property: "muted"
        value: stage.playback.muted
    }
    Binding {
        target: stage.video
        when: stage.video !== null
        property: "loop"
        value: stage.playback.loop
    }
    Binding {
        target: stage.video
        when: stage.video !== null
        property: "speed"
        value: stage.playback.speed
    }

    // The source playing and its last position (positionMs moves at most
    // 4 times a second), remembered when it changes or goes; `resumed`
    // once per source (a resize restarts the player, ready again).
    property string held: ""
    property int heldAt: 0
    property bool resumed: false
    readonly property int position: video ? video.positionMs : 0

    onPositionChanged: if (position > 0)
        heldAt = position

    function leave() {
        if (held !== "" && heldAt > 0)
            Viewer.remember(held, heldAt);
        held = video ? video.source : "";
        heldAt = 0;
        resumed = false;
    }

    Connections {
        target: stage.video

        function onStatusChanged() {
            if (stage.video.status !== "ready" || stage.resumed)
                return;
            stage.resumed = true;
            const at = Viewer.resumeAt(stage.video.source, stage.video.durationMs);
            if (at > 0)
                stage.video.seek(at);
        }

        function onSourceChanged() {
            stage.leave();
            stage.playback.playing = true;
        }
    }

    Component.onDestruction: leave()

    Item {
        anchors.centerIn: parent
        width: stage.video ? Math.round(stage.video.videoWidth * stage.frameScale) : 0
        height: stage.video ? Math.round(stage.video.videoHeight * stage.frameScale) : 0
        visible: stage.frameScale > 0

        CornerRing {
            corner: 10
            band: 5
            ground: Theme.raised
        }
    }

    MouseArea {
        anchors.fill: parent
        enabled: stage.video !== null
        onClicked: stage.playback.playing = !stage.playback.playing
    }
}
