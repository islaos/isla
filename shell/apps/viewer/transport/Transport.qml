// Isla Viewer's transport under a video's well: Play or Pause, the elapsed and total times, the seek bar, the volume with mute on its glyph, Loop and the speed.
import QtQuick
import qs.apps.viewer.parts
import qs.services.state
import "../media.js" as Media

// The mock's `.transport`: a `raised` group 52 tall, radius 22, padding
// 0 12 0 8, gap 8. Play 36 on `fillHover`, glyph 20; the times 44 wide,
// 13 bold tabular (positionMs moves at most 4 times a second); the seek
// bar takes what is left; separators 1 x 24 with 4 more each side; Loop
// is the one accent while on; speed a segmented 0.5x to 2x. Play on an
// ended video starts it again from the start.
Rectangle {
    id: transport

    required property var video
    required property var playback
    property var tips: null

    readonly property bool ended: video !== null && video.ended
    readonly property bool paused: !playback.playing || ended

    function toggle() {
        if (ended) {
            video.seek(0);
            playback.playing = true;
        } else {
            playback.playing = !playback.playing;
        }
    }

    implicitHeight: 52
    radius: 22
    color: Theme.raised

    component Time: Text {
        width: 44
        anchors.verticalCenter: parent.verticalCenter
        horizontalAlignment: Text.AlignHCenter
        font.family: Theme.font
        font.pixelSize: Theme.fs(13)
        font.weight: Font.Bold
        font.features: {
            "tnum": 1
        }
        color: Theme.ink
        renderType: Theme.textRendering
    }
    component Divider: Item {
        anchors.verticalCenter: parent.verticalCenter
        width: 9
        height: 24

        Rectangle {
            anchors.centerIn: parent
            width: 1
            height: 24
            color: Theme.fillHover
        }
    }

    Row {
        id: row

        x: 8
        anchors.verticalCenter: parent.verticalCenter
        spacing: 8

        ViewerButton {
            anchors.verticalCenter: parent.verticalCenter
            filled: true
            glyphSize: 20
            glyph: transport.paused ? Theme.glyph.play : Theme.glyph.pause
            tipTitle: transport.paused ? qsTrId("viewer.transport.play") : qsTrId("viewer.transport.pause")
            tipKey: "Space" // i18n: not text
            tips: transport.tips
            onClicked: transport.toggle()
        }
        Time {
            text: Media.clock(transport.video ? transport.video.positionMs : 0)
        }
        SeekBar {
            anchors.verticalCenter: parent.verticalCenter
            // The rest of the row: 310 of fixed parts, 10 gaps of 8.
            width: Math.max(48, transport.width - 8 - 12 - 310 - 80 - speeds.implicitWidth)
            video: transport.video
        }
        Time {
            text: Media.clock(transport.video ? transport.video.durationMs : 0)
        }
        Divider {}
        ViewerButton {
            anchors.verticalCenter: parent.verticalCenter
            available: transport.video !== null && transport.video.hasAudio
            glyph: transport.playback.muted || transport.playback.volume === 0 ? Theme.glyph.volumeOff : Theme.glyph.volumeHigh
            tipTitle: transport.playback.muted ? qsTrId("viewer.transport.unmute") : qsTrId("viewer.transport.mute")
            tipKey: "M"
            tips: transport.tips
            onClicked: transport.playback.muted = !transport.playback.muted
        }
        VolumeBar {
            anchors.verticalCenter: parent.verticalCenter
            opacity: transport.video !== null && transport.video.hasAudio ? 1 : 0.4
            enabled: opacity === 1
            playback: transport.playback
        }
        Divider {}
        ViewerButton {
            anchors.verticalCenter: parent.verticalCenter
            glyph: Theme.glyph.repeat
            on: transport.playback.loop
            tipTitle: qsTrId("viewer.transport.loop")
            tipKey: "R"
            tips: transport.tips
            onClicked: transport.playback.loop = !transport.playback.loop
        }
        MiniSegmented {
            id: speeds

            anchors.verticalCenter: parent.verticalCenter
            options: [[0.5, "0.5x", qsTrId("viewer.transport.speed"), "[ ]"], [1, "1x", qsTrId("viewer.transport.speed"), "[ ]"], [1.5, "1.5x", qsTrId("viewer.transport.speed"), "[ ]"], [2, "2x", qsTrId("viewer.transport.speed"), "[ ]"]]
            chosen: [transport.playback.speed]
            tips: transport.tips
            onPicked: value => transport.playback.speed = value
        }
    }
}
