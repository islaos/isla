pragma ComponentBehavior: Bound

// The player's lyric strip: the current line under the header, rolling up on each change; a click opens the lyrics.
import QtQuick
import qs.apps.spotify
import qs.apps.spotify.kit
import qs.services.state
import qs.ui

// 556 x 32 at (12, 104) in the player. `available`: synced lyrics and the
// lyricStrip setting on (the player makes room only then). `previewMs`
// (>= 0 while the scrubber is dragged) shows that moment's line, dimmed and
// without rolling. Lines are 400 15/20; a new line rolls in 14 px from below
// (300 ms OutCubic) while the old one leaves upward; reduced motion swaps.
Item {
    id: strip

    readonly property bool available: Spotify.lyricStrip && line.available
    property real previewMs: -1

    signal openLyrics

    implicitWidth: 556
    implicitHeight: 32
    visible: available
    activeFocusOnTab: available
    Accessible.role: Accessible.Button
    Accessible.name: "Open the lyrics"

    Keys.onPressed: event => {
        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
            strip.openLyrics();
            event.accepted = true;
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: 10
        color: mouse.containsMouse ? Theme.fill : "transparent"

        Behavior on color {
            ColorAnimation {
                duration: 120
                easing.type: Easing.OutCubic
            }
        }
    }

    FocusRing {
        shown: strip.activeFocus
        radius: 10
    }

    Glyph {
        x: 8
        width: 9
        anchors.verticalCenter: parent.verticalCenter
        size: 15
        text: Icons.lyricsMicrophone
        color: Theme.inkFaint
    }

    LyricLine {
        id: line

        x: 27
        y: 6
        width: 556 - 27 - 27
        pixelSize: 15
        rollDistance: 14
        previewMs: strip.previewMs
    }

    Glyph {
        x: 556 - 8 - 9
        width: 9
        anchors.verticalCenter: parent.verticalCenter
        size: 14
        text: Icons.lyricsExpand
        color: Theme.inkFaint
        opacity: mouse.containsMouse ? 1 : 0

        Behavior on opacity {
            NumberAnimation {
                duration: 120
            }
        }
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: strip.openLyrics()
    }
}
