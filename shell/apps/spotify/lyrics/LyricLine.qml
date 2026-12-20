pragma ComponentBehavior: Bound

// One rolling lyric line for any surface (player strip, panel media card, glances, bubbles): the current line, word by word, or a break.
import QtQuick
import qs.apps.spotify
import qs.apps.spotify.kit
import qs.services.state
import qs.ui
import qs.apps.spotify.lyrics.lines

// Shows Spotify's current lyric line at `pixelSize` (line height 4/3 of
// it), on one line, clipped to its width and to `clipPadding` px above and
// below (the room the roll moves in). Each new line rolls in
// `rollDistance` px from below (300 ms OutCubic) while the old one leaves
// upward; under reduced motion lines swap. Before the first line it reads
// "Lyrics start in m:ss"; a break shows three breathing dots.
//   live        holds Spotify.active (polling and the position clock) while
//               true; set it while the line is on screen
//   available   synced lyrics are playing (hide the line otherwise)
//   previewMs   >= 0 shows that moment's line instead, dimmed, no roll
//   contentWidth  the width the current line needs (a glance can spring to it)
Item {
    id: lyricLine

    property bool live: false
    property real pixelSize: 13
    property real previewMs: -1
    property real rollDistance: Math.round(pixelSize * Theme.text * 14 / 15)
    property real clipPadding: 6
    property color color: Theme.ink
    // 700 on the panel card and glances; 400 in the player's strip.
    property bool bold: false
    readonly property bool available: Spotify.track !== null && Spotify.lyricsSynced
    readonly property real contentWidth: (front ? a : b).contentWidth

    readonly property bool previewing: previewMs >= 0
    // The previewed moment on the lyrics clock (offset applied).
    readonly property real atMs: previewMs + Spotify.lyricsOffsetMs
    readonly property int line: !available ? -2 : previewing ? (Spotify.lyrics.lines.length > 0 ? Spotify.clock.lineAt(atMs) : -1) : Spotify.currentLine
    readonly property real lineHeight: Math.round(pixelSize * Theme.text * 4 / 3)

    // a is in front while true.
    property bool front: true

    implicitHeight: lineHeight

    onLineChanged: {
        const roll = !previewing && !Theme.reducedMotion && line >= -1 && (front ? a : b).index >= -1;
        const incoming = front ? b : a;
        const outgoing = front ? a : b;
        if (!roll) {
            outgoing.place(line);
            incoming.place(-2);
            return;
        }
        incoming.enter(line);
        outgoing.leave();
        front = !front;
    }

    Component.onCompleted: a.place(line)

    ActiveHold {
        when: lyricLine.live
    }

    Item {
        y: -lyricLine.clipPadding
        width: lyricLine.width
        height: lyricLine.lineHeight + 2 * lyricLine.clipPadding
        clip: true

        LyricSlot {
            id: a

            host: lyricLine
        }

        LyricSlot {
            id: b

            host: lyricLine
        }
    }
}
