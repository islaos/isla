pragma ComponentBehavior: Bound

// One line of the lyrics view: a timed line (current in ink, word by word, a break's dots) or a plain text line.
import QtQuick
import qs.apps.spotify
import qs.services.state
import qs.ui.motion

// 22/30 bold in a 12 px rounded box (20 px side margin, 4/64/4/10 padding)
// for timed lines: the current one ink, others ink faint (light: ink 62%,
// 3:1, AA for this large bold text; faint would sit too close to ink to
// tell the current line apart); hover shows the hover surface, ink dim and
// the line's time at the right, a focus ring marks the keyboard line, a
// click seeks. Plain lines are 19/28 regular ink, blank ones 14 px.
Item {
    id: row

    // { t, text, words } of a timed line, or { text } of a plain one.
    property var line: ({ t: 0, text: "", words: null })
    property bool plain: false
    property bool current: false
    property bool focused: false
    property bool wordMode: false
    property real endMs: 0
    property real positionMs: 0
    property real progress: 0
    readonly property bool isBreak: !plain && line.text === ""
    readonly property bool hovered: mouse.containsMouse && !plain

    signal seek

    // A 600 ms accent tint after a seek from this line.
    function flash() {
        flashAnim.restart();
    }

    width: parent ? parent.width : 580
    // A break keeps the 4 px padding of every line around its 30 px of dots.
    height: plain ? (line.text === "" ? 14 : 30) : isBreak ? 38 : Math.max(1, label.lineCount) * 30 + 8

    // Under the box, so the focus ring stays on top of it.
    HoverFill {
        anchors.fill: box
        radius: box.radius
        color: Theme.hover
        on: row.hovered
        duration: 120
    }

    Rectangle {
        id: box

        x: 20
        width: row.width - 40
        height: row.height
        radius: 12
        visible: !row.plain
        color: "transparent"
        border.width: row.focused ? 2 : 0
        border.color: Theme.accent

        Rectangle {
            id: flashFill

            anchors.fill: parent
            radius: parent.radius
            color: Theme.accentTint
            opacity: 0
        }
    }

    SequentialAnimation {
        id: flashAnim

        PropertyAction {
            target: flashFill
            property: "opacity"
            value: 1
        }
        PauseAnimation {
            duration: 480
        }
        NumberAnimation {
            target: flashFill
            property: "opacity"
            to: 0
            duration: 120
        }
    }

    Text {
        id: label

        x: 30
        y: row.plain ? 1 : 4
        width: row.width - 30 - (row.plain ? 30 : 84)
        visible: !row.isBreak && !(row.current && row.wordMode && row.line.words)
        text: row.line.text
        wrapMode: Text.Wrap
        font.family: Theme.font
        font.pixelSize: Theme.fs(row.plain ? 19 : 22)
        font.weight: row.plain ? Font.Normal : Font.Bold
        lineHeight: Math.round((row.plain ? 28 : 30) * Theme.text)
        lineHeightMode: Text.FixedHeight
        color: row.plain || row.current ? Theme.ink : row.hovered ? Theme.inkDim : Theme.dark ? Theme.inkFaint : Qt.alpha(Theme.ink, 0.62)
        renderType: Theme.textRendering

        Behavior on color {
            ColorAnimation {
                duration: 260
                easing.type: Easing.OutCubic
            }
        }
    }

    Loader {
        x: 30
        y: 4
        width: label.width
        active: row.current && row.wordMode && row.line.words !== null && !row.plain

        sourceComponent: WordLine {
            width: label.width
            words: row.line.words
            endMs: row.endMs
            positionMs: row.positionMs
        }
    }

    BreakDots {
        x: 30
        y: 4
        height: 30
        visible: row.isBreak
        progress: row.current ? row.progress : 0
        breathing: row.current
        // Unlit dots match the other lines (light: ink 62%).
        restAlpha: Theme.dark ? 0.34 : 0.62
    }

    Text {
        anchors.right: box.right
        anchors.rightMargin: 12
        anchors.verticalCenter: box.verticalCenter
        visible: !row.plain && !row.isBreak
        opacity: row.hovered || row.focused ? 1 : 0
        text: Spotify.formatTime(row.line.t)
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        font.features: {
            "tnum": 1
        }
        color: Theme.inkFaint
        renderType: Theme.textRendering

        Behavior on opacity {
            NumberAnimation {
                duration: 120
                easing.type: Easing.OutCubic
            }
        }
    }

    MouseArea {
        id: mouse

        anchors.fill: box
        enabled: !row.plain && !row.isBreak
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: row.seek()
    }
}
