pragma ComponentBehavior: Bound

// The lyrics pane: lines following the playhead on a spring, free scroll with a follow chip, 48 px fades at both edges.
import QtQuick
import qs.apps.spotify
import qs.services.state
import qs.ui
import qs.apps.spotify.lyrics

// Shows Spotify.lyrics when timed (word, synced) or plain. Following keeps
// the current line at 36% of the pane (spring 0.5/0.86); the wheel frees
// the scroll, and the chip, F, or 6 s without a wheel step follow again.
// Up/Down focus a line (moveFocus), Enter seeks to it (seekFocused).
Item {
    id: pane

    readonly property var lyrics: Spotify.lyrics
    readonly property bool plain: lyrics.state === "plain"
    readonly property var rows: plain ? lyrics.plain.split("\n").map(text => ({
                text: text
            })) : lyrics.lines
    readonly property int current: Spotify.currentLine
    property bool following: true
    property int focusLine: -1
    readonly property real maxScroll: Math.max(0, view.contentHeight - height + 40)
    property bool _snapNext: false

    function targetFor(i) {
        const item = view.repeater.itemAt(Math.max(0, i));
        if (!item)
            return 0;
        return Math.max(0, Math.min(maxScroll, view.columnY + item.y + item.height / 2 - height * 0.36));
    }

    function setFollow(on) {
        following = on;
        idle.stop();
        if (on) {
            focusLine = -1;
            scroll.target = plain ? scroll.target : targetFor(current);
        }
    }

    function scrollBy(px) {
        if (rows.length === 0)
            return;
        if (!plain) {
            following = false;
            idle.restart();
        }
        scroll.target = Math.max(0, Math.min(maxScroll, scroll.target + px));
    }

    // Up/Down: the keyboard line, skipping breaks; scrolls to it.
    function moveFocus(delta) {
        if (plain || rows.length === 0)
            return;
        let i = Math.max(0, Math.min(rows.length - 1, (focusLine >= 0 ? focusLine : Math.max(0, current)) + delta));
        while (rows[i].text === "" && i > 0 && i < rows.length - 1)
            i += delta;
        following = false;
        idle.stop();
        focusLine = i;
        scroll.target = targetFor(i);
    }

    function seekTo(i) {
        const line = lyrics.lines[i];
        if (!line)
            return;
        Spotify.seek(Math.max(0, line.t - Spotify.lyricsOffsetMs + 30));
        const row = view.repeater.itemAt(i) as LyricRow;
        if (row)
            row.flash();
        setFollow(true);
    }

    function seekFocused() {
        if (focusLine < 0)
            return false;
        seekTo(focusLine);
        return true;
    }

    // New lyrics: start following, placed at once on the current line once
    // the column has laid the new rows out.
    function rebuild() {
        following = true;
        focusLine = -1;
        idle.stop();
        _snapNext = true;
    }

    function place() {
        scroll.target = plain ? 0 : targetFor(current);
        scroll.snap();
    }

    onLyricsChanged: rebuild()
    onCurrentChanged: if (following && !plain)
        scroll.target = targetFor(current)
    onHeightChanged: place()

    Spring {
        id: scroll

        response: 0.5
        dampingFraction: 0.86
    }

    Timer {
        id: idle

        interval: 6000
        onTriggered: pane.setFollow(true)
    }

    LyricViewport {
        id: view

        anchors.fill: parent
        rows: pane.rows
        plain: pane.plain
        wordMode: pane.lyrics.state === "word"
        current: pane.current
        focusLine: pane.focusLine
        scrollValue: scroll.value
        onSeek: index => pane.seekTo(index)
        onLaidOut: {
            if (pane._snapNext) {
                pane._snapNext = false;
                pane.place();
            }
        }
    }

    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => {
            const touch = event.pixelDelta.y !== 0;
            pane.scrollBy(touch ? -event.pixelDelta.y * 2 : -event.angleDelta.y / 120 * 90);
        }
    }

    FollowChip {
        shown: !pane.following && !pane.plain && pane.rows.length > 0
        anchors.horizontalCenter: parent.horizontalCenter
        bottomY: pane.height - 10
        onClicked: pane.setFollow(true)
    }
}
