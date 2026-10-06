pragma ComponentBehavior: Bound

// The pager dots under the pill: one per glance, shown on every move and hidden 1.3 s after the last.
import QtQuick
import QtQuick.Effects
import qs.glances
import qs.services.state
import qs.ui

// SPEC 4.1 and 6: a capsule of the resting pill 5 px under it (padding 4 6, gap
// 4, radius 7), one 5 px dot per entry; the current one is 16 px wide,
// the width and opacity (0.4 to 1) blend by distance from the position.
// In 220 ms OutCubic (sliding down 6 px from scale 0.9), out 180 ms
// InQuad. A def with `attention`, a temporary glance and Pending get
// the accent, a live activity the success green. Hidden while a view, an app, the
// menu or edit mode is up, and during far jumps.
Item {
    id: dots

    required property var deck
    // The window's IslaShape: the capsule hangs from its bottom centre.
    required property Item shape
    readonly property IslaShape pill: shape as IslaShape

    readonly property bool blocked: deck.openView !== "" || deck.appOpen || deck.menu.open || deck.edit.on
    property bool on: false

    // Shows the dots and restarts their 1.3 s linger.
    function show() {
        if (blocked)
            return;
        on = true;
        linger.restart();
    }

    // A position change, read once the call that made it is done: Deck.jump
    // snaps the position before it raises `jumping`, and a far jump hides them.
    function moved() {
        if (!deck.jumping)
            show();
    }

    function toneOf(entry) {
        const d = Glances.def(entry.id);
        if ((d && d.attention) || entry.kind === "temp" || entry.kind === "pending")
            return Theme.accent;
        return entry.kind === "live" ? Theme.successFill : Theme.ink;
    }

    onBlockedChanged: {
        if (blocked)
            on = false;
    }

    Connections {
        target: dots.deck.pos

        function onValueChanged() {
            Qt.callLater(dots.moved);
        }
    }

    // Leaving edit mode shows the new order.
    Connections {
        target: dots.deck.edit

        function onOnChanged() {
            if (!dots.deck.edit.on)
                Qt.callLater(dots.show);
        }
    }

    Timer {
        id: linger

        interval: 1300
        onTriggered: dots.on = false
    }

    Rectangle {
        id: capsule

        readonly property real shown: dots.on ? 1 : 0

        x: dots.pill ? Math.round(dots.pill.x + dots.pill.shoulder + (dots.pill.bodyWidth - width) / 2) : 0
        y: (dots.pill ? dots.pill.bodyHeight : 32) + 5 + (1 - progress) * -6
        width: row.implicitWidth + 12
        height: 13
        radius: 7
        color: Theme.rest
        opacity: progress
        scale: Theme.reducedMotion ? 1 : 0.9 + 0.1 * progress
        visible: progress > 0.001
        transformOrigin: Item.Top

        property real progress: shown

        Behavior on progress {
            NumberAnimation {
                duration: dots.on ? 220 : 180
                easing.type: dots.on ? Easing.OutCubic : Easing.InQuad
            }
        }

        // The resting pill's shadow (Light sets it off a light wallpaper).
        RectangularShadow {
            anchors.fill: parent
            z: -1
            radius: capsule.radius
            blur: 12
            offset.y: 3
            color: Theme.restShadow
            visible: Theme.restShadow.a > 0.002
        }

        Row {
            id: row

            x: 6
            y: 4
            spacing: 4

            Repeater {
                model: dots.deck.entries

                Rectangle {
                    required property var modelData
                    required property int index
                    readonly property real k: 1 - Math.min(1, Math.abs(index - dots.deck.pos.value))

                    width: 5 + 11 * k
                    height: 5
                    radius: 2.5
                    color: dots.toneOf(modelData)
                    opacity: 0.4 + 0.6 * k
                }
            }
        }
    }
}
