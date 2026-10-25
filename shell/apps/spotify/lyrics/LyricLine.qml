pragma ComponentBehavior: Bound

// One rolling lyric line for any surface (player strip, panel media card, glances, bubbles): the current line, word by word, or a break.
import QtQuick
import qs.apps.spotify
import qs.apps.spotify.kit
import qs.services.state
import qs.ui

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

        Slot {
            id: a
        }

        Slot {
            id: b
        }
    }

    // One line's content; two of them alternate to roll.
    component Slot: Item {
        id: slot

        property int index: -2
        readonly property var lines: Spotify.lyrics.lines
        readonly property bool isBreak: index >= 0 && index < lines.length && lines[index].text === ""
        readonly property bool wordMode: index >= 0 && index < lines.length && lines[index].words !== null && Spotify.lyrics.state === "word"
        readonly property real contentWidth: index === -1 ? wait.implicitWidth : isBreak ? dots.implicitWidth : wordMode ? words.implicitWidth : label.implicitWidth

        function place(i) {
            both.stop();
            index = i;
            y = lyricLine.clipPadding;
            opacity = i === -2 ? 0 : 1;
        }

        function enter(i) {
            index = i;
            anim.from = lyricLine.clipPadding + lyricLine.rollDistance;
            anim.to = lyricLine.clipPadding;
            fade.from = 0;
            fade.to = 1;
            both.restart();
        }

        function leave() {
            anim.from = y;
            anim.to = lyricLine.clipPadding - lyricLine.rollDistance;
            fade.from = opacity;
            fade.to = 0;
            both.restart();
        }

        y: lyricLine.clipPadding
        width: lyricLine.width
        height: lyricLine.lineHeight
        opacity: 0

        ParallelAnimation {
            id: both

            NumberAnimation {
                id: anim

                target: slot
                property: "y"
                duration: 300
                easing.type: Easing.OutCubic
            }
            NumberAnimation {
                id: fade

                target: slot
                property: "opacity"
                duration: 260
                easing.type: Easing.OutCubic
            }
        }

        Row {
            id: wait

            visible: slot.index === -1
            height: parent.height
            spacing: 6

            Glyph {
                anchors.verticalCenter: parent.verticalCenter
                size: Math.round(lyricLine.pixelSize * 13 / 15)
                text: Icons.note
                color: Theme.inkFaint
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "Lyrics start in " + (slot.index === -1 && slot.lines.length > 0 ? Spotify.formatTime(lyricLine.previewing ? Math.max(0, slot.lines[0].t - lyricLine.atMs) : Spotify.lyricsUntilFirstMs) : "")
                font.family: Theme.font
                font.pixelSize: Theme.fs(lyricLine.pixelSize)
                color: Theme.inkFaint
                renderType: Theme.textRendering
            }
        }

        BreakDots {
            id: dots

            visible: slot.isBreak
            height: parent.height
            size: Math.max(5, Math.round(lyricLine.pixelSize * 6 / 15))
            spacing: size
            filling: false
            restAlpha: 0.6
            breathing: slot.isBreak && slot.opacity > 0
        }

        Text {
            id: label

            width: parent.width
            anchors.verticalCenter: parent.verticalCenter
            visible: slot.index >= 0 && !slot.isBreak && !slot.wordMode
            text: slot.index >= 0 && slot.index < slot.lines.length ? slot.lines[slot.index].text : ""
            elide: Text.ElideRight
            font.family: Theme.font
            font.pixelSize: Theme.fs(lyricLine.pixelSize)
            font.weight: lyricLine.bold ? Font.Bold : Font.Normal
            color: lyricLine.previewing ? Theme.inkDim : lyricLine.color
            renderType: Theme.textRendering
        }

        WordLine {
            id: words

            visible: slot.wordMode && !slot.isBreak
            words: slot.wordMode ? slot.lines[slot.index].words : []
            lineIndex: slot.index
            live: !lyricLine.previewing
            atMs: lyricLine.atMs
            pixelSize: lyricLine.pixelSize
            bold: lyricLine.bold
            lineHeight: lyricLine.lineHeight
            inkColor: lyricLine.previewing ? Theme.inkDim : lyricLine.color
            restColor: Theme.inkFaint
        }
    }
}
