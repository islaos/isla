// Quick Look's video player: Isla.Viewer's ViewVideo, so the sandboxed player decodes and the island only draws its frames and plays its PCM.
import QtQuick
import qs.apps.files
import qs.apps.files.widgets
import qs.apps.viewer.native
import qs.services.state
import qs.ui
import "../../../viewer/media.js" as Media

// Plays with sound at once; a click or K pauses, the scrubber seeks. The
// player is loaded through ViewerKit (a shell without Isla.Viewer shows
// the card instead, MediaBody checks first), and starts once per file:
// the box is the area this item leaves above the controls.
Item {
    id: media

    // A local file's path.
    property string source
    readonly property var video: loader.item
    readonly property real duration: video?.durationMs ?? 0
    readonly property real position: video?.positionMs ?? 0
    readonly property bool failed: video?.status === "error"
    readonly property bool ready: video?.status === "ready"
    // Paused by the click, or ended and waiting for another one.
    property bool paused: false
    readonly property bool playing: ready && !paused && !video.ended

    function toggle() {
        if (!video)
            return;
        if (video.ended) {
            // Playing again past the end starts over (ViewVideo seeks to 0).
            video.playing = false;
            paused = false;
        } else {
            paused = !paused;
        }
        video.playing = !paused;
    }

    function seekTo(ms) {
        video?.seek(Math.round(ms));
    }

    function clock(ms) {
        const s = Math.floor(Math.max(0, ms) / 1000);
        const h = Math.floor(s / 3600);
        const m = Math.floor(s / 60) % 60;
        const pad = v => String(v).padStart(2, "0");
        return h > 0 ? h + ":" + pad(m) + ":" + pad(s % 60) : m + ":" + pad(s % 60);
    }

    Loader {
        id: loader

        anchors.fill: parent
        anchors.margins: 12
        anchors.bottomMargin: controls.height + 12
        sourceComponent: ViewerKit.video
        onLoaded: {
            item.source = Qt.binding(() => media.source);
            item.playing = true;
        }
    }

    MouseArea {
        anchors.fill: loader
        enabled: media.ready
        cursorShape: Qt.PointingHandCursor
        onClicked: media.toggle()
    }

    // Paused: a play mark over the frame (on the video image, so a black
    // disc and a white glyph in both modes).
    Rectangle {
        anchors.centerIn: loader
        width: 64
        height: 64
        radius: 32
        color: Qt.alpha("#000000", 0.55)
        visible: media.ready && !media.playing
        opacity: visible ? 1 : 0

        Glyph {
            anchors.centerIn: parent
            text: FileIcons.play
            size: 30
            color: "#ffffff"
        }
    }

    Text {
        anchors.centerIn: loader
        width: loader.width - 48
        visible: media.failed
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.WordWrap
        text: media.failed ? Media.errorWords(media.video.error, media.video.limit, true)[0] : ""
        font.family: Theme.font
        font.pixelSize: Theme.fs(13)
        color: Theme.inkDim
        renderType: Theme.textRendering
    }

    QuickLookControls {
        id: controls

        owner: media
        position: media.position
        duration: media.duration
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: 14
        height: 34
    }
}
