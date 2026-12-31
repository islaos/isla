pragma ComponentBehavior: Bound

// The player's lyric strip: the current line under the header, rolling up on each change; a click opens the lyrics.
import QtQuick
import qs.apps.spotify
import qs.apps.spotify.kit
import qs.services.state
import qs.ui
import qs.ui.motion
import qs.apps.spotify.lyrics.lines

// 556 x 32 at (12, 104) in the player. `available`: synced lyrics and the
// lyricStrip setting on (the player makes room only then). `previewMs`
// (>= 0 while the scrubber is dragged) shows that moment's line, dimmed and
// without rolling. Lines are 400 15/20; a new line rolls in 14 px from below
// (300 ms OutCubic) while the old one leaves upward; reduced motion swaps.
Item {
    id: strip

    readonly property bool available: Spotify.lyricStrip && line.available
    // A song with no lyrics keeps the strip and says so, so the player does
    // not jump between songs (the mock's "No lyrics keeps the strip").
    readonly property bool missing: Spotify.lyricStrip && Spotify.track !== null && (Spotify.lyrics.state === "missing" || Spotify.lyrics.state === "unavailable")
    readonly property bool placed: available || missing
    property real previewMs: -1

    signal openLyrics

    implicitWidth: 556
    implicitHeight: 32
    visible: placed
    activeFocusOnTab: placed
    Accessible.role: Accessible.Button
    Accessible.name: qsTrId("spotify.lyricStrip.openTheLyrics")

    Keys.onPressed: event => {
        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
            strip.openLyrics();
            event.accepted = true;
        }
    }

    HoverFill {
        anchors.fill: parent
        radius: 10
        color: Theme.fill
        on: mouse.containsMouse
        duration: 120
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

    Text {
        x: 27
        width: 556 - 27 - 27
        anchors.verticalCenter: parent.verticalCenter
        visible: strip.missing
        text: qsTrId("spotify.lyricStrip.noLyricsForThisSong")
        elide: Text.ElideRight
        font.family: Theme.font
        font.pixelSize: Theme.fs(15)
        color: Theme.inkFaint
        renderType: Theme.textRendering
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
