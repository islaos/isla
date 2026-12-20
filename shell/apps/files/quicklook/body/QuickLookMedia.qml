// Quick Look's video and audio player, loaded apart so a missing QtMultimedia only fails here.
import QtQuick
import QtMultimedia
import qs.apps.files
import qs.apps.files.widgets
import qs.services.state
import qs.ui

// Video and audio for Quick Look. A file of its own because QtMultimedia
// is optional: MediaBody loads it through a Loader, so when the module is
// missing only this file fails and the card says so. Plays with sound at
// once; a click or K pauses, the scrubber seeks.
Item {
    id: media

    property url source
    property bool audioOnly: false
    property var entry: null
    readonly property real duration: player.duration
    readonly property bool playing: player.playbackState === MediaPlayer.PlayingState

    function toggle() {
        if (playing)
            player.pause();
        else
            player.play();
    }

    function clock(ms) {
        const s = Math.floor(Math.max(0, ms) / 1000);
        const h = Math.floor(s / 3600);
        const m = Math.floor(s / 60) % 60;
        const pad = v => String(v).padStart(2, "0");
        return h > 0 ? h + ":" + pad(m) + ":" + pad(s % 60) : m + ":" + pad(s % 60);
    }

    MediaPlayer {
        id: player

        source: media.source
        videoOutput: video
        audioOutput: AudioOutput {}
        Component.onCompleted: play()
    }

    VideoOutput {
        id: video

        anchors.fill: parent
        anchors.margins: 12
        anchors.bottomMargin: controls.height + 12
        visible: !media.audioOnly
        fillMode: VideoOutput.PreserveAspectFit
    }

    // Audio has nothing to draw: its picture and name stand in.
    Column {
        anchors.centerIn: video
        visible: media.audioOnly
        spacing: 14

        FileThumb {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 140
            height: 140
            radius: 22
            entry: media.entry
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: media.entry ? media.entry.name : ""
            font.family: Theme.font
            font.pixelSize: Theme.fs(16)
            font.weight: Font.Bold
            color: Theme.ink
            renderType: Theme.textRendering
        }
    }

    MouseArea {
        anchors.fill: video
        cursorShape: Qt.PointingHandCursor
        onClicked: media.toggle()
    }

    // Paused: a play mark over the frame (on the video image, so a black
    // disc and a white glyph in both modes).
    Rectangle {
        anchors.centerIn: video
        width: 64
        height: 64
        radius: 32
        color: Qt.alpha("#000000", 0.55)
        visible: !media.playing && !media.audioOnly && player.error === MediaPlayer.NoError
        opacity: visible ? 1 : 0

        Glyph {
            anchors.centerIn: parent
            text: FileIcons.play
            size: 30
            color: "#ffffff"
        }
    }

    Text {
        anchors.centerIn: video
        width: video.width - 48
        visible: player.error !== MediaPlayer.NoError
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.WordWrap
        text: "Can't play this file: " + player.errorString
        font.family: Theme.font
        font.pixelSize: Theme.fs(13)
        color: Theme.inkDim
        renderType: Theme.textRendering
    }

    QuickLookControls {
        id: controls

        engine: player
        owner: media
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: 14
        height: 34
    }
}
