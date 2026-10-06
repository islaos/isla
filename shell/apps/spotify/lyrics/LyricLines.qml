pragma ComponentBehavior: Bound

// The lyrics pane: lines following the playhead on a spring, free scroll with a follow chip, 48 px fades at both edges.
import QtQuick
import QtQuick.Effects
import qs.apps.spotify
import qs.services.state
import qs.ui
import "../service/lyrics/lyrics.js" as Lyrics

// Shows Spotify.lyrics when timed (word, synced) or plain. Following keeps
// the current line at 36% of the pane (spring 0.5/0.86); the wheel frees
// the scroll, and the chip, F, or 6 s without a wheel step follow again.
// Up/Down focus a line (moveFocus), Enter seeks to it (seekFocused).
Item {
    id: pane

    readonly property var lyrics: Spotify.lyrics
    readonly property bool plain: lyrics.state === "plain"
    readonly property var rows: plain ? lyrics.plain.split("\n").map(text => ({ text: text })) : lyrics.lines
    readonly property int current: Spotify.currentLine
    property bool following: true
    property int focusLine: -1
    readonly property real maxScroll: Math.max(0, content.height - height + 40)
    property bool _snapNext: false

    function targetFor(i) {
        const item = repeater.itemAt(Math.max(0, i));
        if (!item)
            return 0;
        return Math.max(0, Math.min(maxScroll, column.y + item.y + item.height / 2 - height * 0.36));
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
        const row = repeater.itemAt(i) as LyricRow;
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
    onCurrentChanged: if (following && !plain) scroll.target = targetFor(current)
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

    Item {
        id: viewport

        anchors.fill: parent
        clip: true
        layer.enabled: true
        // At the screen's pixels: the island scales its views (Theme.ui),
        // and a layer drawn at its own size would blur the lyrics.
        layer.textureSize: Qt.size(Math.ceil(width * Theme.ui * Screen.devicePixelRatio), Math.ceil(height * Theme.ui * Screen.devicePixelRatio))
        layer.effect: MultiEffect {
            maskEnabled: true
            maskSource: fade
            maskThresholdMin: 0.5
            maskSpreadAtMin: 1
        }

        Item {
            id: content

            objectName: "lyricsContent"

            width: parent.width
            y: -Math.round(scroll.value)
            height: column.y + column.height + 22 + footer.height + 120

            Column {
                id: column

                y: 40
                width: parent.width
                spacing: pane.plain ? 0 : 6
                onPositioningComplete: {
                    if (pane._snapNext) {
                        pane._snapNext = false;
                        pane.place();
                    }
                }

                Repeater {
                    id: repeater

                    model: pane.rows

                    delegate: LyricRow {
                        required property var modelData
                        required property int index

                        line: modelData
                        plain: pane.plain
                        wordMode: pane.lyrics.state === "word"
                        current: !pane.plain && index === pane.current
                        focused: index === pane.focusLine
                        endMs: pane.plain ? 0 : Lyrics.lineEnd(pane.rows, index)
                        positionMs: current ? Spotify.lyricsPositionMs : 0
                        progress: current ? Spotify.currentLineProgress : 0
                        onSeek: pane.seekTo(index)
                    }
                }
            }

            Text {
                id: footer

                x: 30
                y: column.y + column.height + 22
                text: pane.plain ? "Lyrics from LRCLIB \u00b7 no timing, scroll to read" : "Lyrics from LRCLIB"
                font.family: Theme.font
                // 11.5 px: pixelSize is an int, points are not (96 dpi).
                font.pointSize: Theme.pt(11.5)
                lineHeight: Math.round(14 * Theme.text)
                lineHeightMode: Text.FixedHeight
                color: Theme.inkFaint
                renderType: Theme.textRendering
            }
        }
    }

    // The fades: transparent at both edges, opaque 48 px in. An alpha mask
    // (only its alpha counts), so "white" here is no drawn color.
    Item {
        id: fade

        anchors.fill: parent
        layer.enabled: true
        visible: false

        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop {
                    position: 0
                    color: "transparent"
                }
                GradientStop {
                    position: 48 / fade.height
                    color: "white"
                }
                GradientStop {
                    position: 1 - 48 / fade.height
                    color: "white"
                }
                GradientStop {
                    position: 1
                    color: "transparent"
                }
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
