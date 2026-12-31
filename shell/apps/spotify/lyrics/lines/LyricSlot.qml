pragma ComponentBehavior: Bound

// One line's content for LyricLine; two of them alternate to roll.
import QtQuick
import qs.apps.spotify
import qs.apps.spotify.kit
import qs.services.state
import qs.ui
import qs.apps.spotify.lyrics

// `host` is the LyricLine that owns the slot (its size, colours and clock).
Item {
    id: slot

    required property var host

    property int index: -2
    readonly property var lines: Spotify.lyrics.lines
    readonly property bool isBreak: index >= 0 && index < lines.length && lines[index].text === ""
    readonly property bool wordMode: index >= 0 && index < lines.length && lines[index].words !== null && Spotify.lyrics.state === "word"
    readonly property real contentWidth: index === -1 ? wait.implicitWidth : isBreak ? dots.implicitWidth : wordMode ? words.implicitWidth : label.implicitWidth

    function place(i) {
        both.stop();
        index = i;
        y = host.clipPadding;
        opacity = i === -2 ? 0 : 1;
    }

    function enter(i) {
        index = i;
        anim.from = slot.host.clipPadding + slot.host.rollDistance;
        anim.to = slot.host.clipPadding;
        fade.from = 0;
        fade.to = 1;
        both.restart();
    }

    function leave() {
        anim.from = y;
        anim.to = slot.host.clipPadding - slot.host.rollDistance;
        fade.from = opacity;
        fade.to = 0;
        both.restart();
    }

    y: slot.host.clipPadding
    width: slot.host.width
    height: slot.host.lineHeight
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
            size: Math.round(slot.host.pixelSize * 13 / 15)
            text: Icons.note
            color: Theme.inkFaint
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: qsTrId("spotify.lyricSlot.lyricsStartIn").arg(slot.index === -1 && slot.lines.length > 0 ? Spotify.formatTime(slot.host.previewing ? Math.max(0, slot.lines[0].t - slot.host.atMs) : Spotify.lyricsUntilFirstMs) : "")
            font.family: Theme.font
            font.pixelSize: Theme.fs(slot.host.pixelSize)
            color: Theme.inkFaint
            renderType: Theme.textRendering
        }
    }

    BreakDots {
        id: dots

        visible: slot.isBreak
        height: parent.height
        size: Math.max(5, Math.round(slot.host.pixelSize * 6 / 15))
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
        font.pixelSize: Theme.fs(slot.host.pixelSize)
        font.weight: slot.host.bold ? Font.Bold : Font.Normal
        color: slot.host.previewing ? Theme.inkDim : slot.host.color
        renderType: Theme.textRendering
    }

    WordLine {
        id: words

        visible: slot.wordMode && !slot.isBreak
        words: slot.wordMode ? slot.lines[slot.index].words : []
        lineIndex: slot.index
        live: !slot.host.previewing
        atMs: slot.host.atMs
        pixelSize: slot.host.pixelSize
        bold: slot.host.bold
        lineHeight: slot.host.lineHeight
        inkColor: slot.host.previewing ? Theme.inkDim : slot.host.color
        restColor: Theme.inkFaint
    }
}
