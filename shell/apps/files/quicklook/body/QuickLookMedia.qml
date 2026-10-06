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

    Item {
        id: controls

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: 14
        height: 34

        CircleButton {
            id: playButton

            anchors.verticalCenter: parent.verticalCenter
            diameter: 32
            glyph: media.playing ? FileIcons.pause : FileIcons.play
            label: media.playing ? "Pause" : "Play"
            onClicked: media.toggle()
        }

        Text {
            id: elapsed

            anchors.left: playButton.right
            anchors.leftMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            text: media.clock(player.position)
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            font.features: {
                "tnum": 1
            }
            color: Theme.inkDim
            renderType: Theme.textRendering
        }

        Text {
            id: total

            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            text: media.clock(player.duration)
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            color: Theme.inkDim
            renderType: Theme.textRendering
        }

        Item {
            id: scrubber

            readonly property real ratio: player.duration > 0 ? Math.min(1, player.position / player.duration) : 0

            anchors.left: elapsed.right
            anchors.right: total.left
            anchors.leftMargin: 12
            anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            height: 20

            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width
                height: 4
                radius: 2
                color: Theme.fillHover

                Rectangle {
                    width: parent.width * scrubber.ratio
                    height: parent.height
                    radius: 2
                    color: Theme.accent
                }
            }

            Rectangle {
                x: parent.width * scrubber.ratio - width / 2
                anchors.verticalCenter: parent.verticalCenter
                width: seek.pressed || seek.containsMouse ? 12 : 0
                height: width
                radius: width / 2
                color: Theme.ink

                Behavior on width {
                    NumberAnimation {
                        duration: 120
                    }
                }
            }

            MouseArea {
                id: seek

                function to(x) {
                    if (player.seekable && player.duration > 0)
                        player.setPosition(Math.max(0, Math.min(1, x / width)) * player.duration);
                }

                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onPressed: mouse => to(mouse.x)
                onPositionChanged: mouse => {
                    if (pressed)
                        to(mouse.x);
                }
            }
        }
    }
}
