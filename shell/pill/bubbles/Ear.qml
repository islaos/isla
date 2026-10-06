pragma ComponentBehavior: Bound

// One ear: an arrival's small black drop that comes out from behind the busy island's edge, holds 4 s and goes back.
import QtQuick
import qs.services.state
import qs.ui
import "geometry.js" as Geometry

// SPEC 2.5 (hold 4 s, the user's choice), at 100% notification size: 32
// tall with a 16 bottom radius, the content 10 in and 14 from the far end,
// hung 8 px from its anchor (the island, a bubble or the previous ear) on
// the host's side; every size is multiplied by k (Theme.notice), calls'
// ears included. Offset `o` 0 is out, -(width + 12) fully behind the
// anchor. In: offset 0.42 / 0.66 with a soft overshoot, scale from 0.8, the
// neck thins from 60 ms, the content fades in from 100 ms; hold (the
// pointer over it pauses the count; a ringing call holds until dropped);
// out: offset back with 0.38 / 0.86, the neck thickens, content out first,
// scale to 0.85. Reduced motion: a 140 ms fade in place, no neck.
Item {
    id: ear

    required property var deck
    required property var host
    required property var entry
    // The ear this one chains outward from, or null.
    property var prev: null

    readonly property string key: entry.key
    property string phase: "in"
    // Set once created: the springs start from behind the edge.
    property bool started: false
    property real held: 0
    // Dropped by a click: removed at once, no swell.
    property bool now: false
    // Posed by a dev frame (freeze): removed at once when dropped.
    property bool frozen: false
    readonly property bool reduced: Theme.reducedMotion
    property real fade: reduced ? 0 : 1

    readonly property string side: prev ? prev.side : host.earSide
    readonly property var anchor: prev ? prev.visRect : host.earAnchor
    readonly property bool atPill: !prev && host.earAtPill
    readonly property real k: Theme.notice
    readonly property int bodyHeight: Math.round(32 * k)
    readonly property int bodyRadius: Math.round(16 * k)
    readonly property int padStart: Math.round(10 * k)
    readonly property int hang: Math.round(8 * k)
    readonly property real w: Math.ceil(row.implicitWidth) + padStart + Math.round(14 * k)
    readonly property real hiddenAt: -(w + Math.round(12 * k))

    readonly property Spring o: Spring {
        target: ear.phase === "out" && !ear.reduced || !ear.started ? ear.hiddenAt : 0
        response: ear.phase === "out" ? 0.38 : 0.42
        dampingFraction: ear.phase === "out" ? 0.86 : 0.66
        epsilon: 0.05
    }
    readonly property Spring s: Spring {
        target: ear.phase === "out" && !ear.reduced ? 0.85 : ear.started ? 1 : 0.8
        response: 0.34
        dampingFraction: 0.68
        epsilon: 0.002
    }
    readonly property Spring ink: Spring {
        response: ear.phase === "out" ? 0.15 : 0.3
        dampingFraction: 0.9
        epsilon: 0.002
    }
    readonly property Spring tether: Spring {
        target: 1
        response: 0.5
        dampingFraction: 1
        epsilon: 0.002
    }

    readonly property real drawX: side === "r" ? anchor.r + hang + o.value : anchor.l - hang - w - o.value
    readonly property real vw: w * s.value
    readonly property real vl: side === "r" ? drawX : drawX + w - vw
    readonly property var visRect: ({
            l: vl,
            r: vl + vw,
            t: 0,
            b: bodyHeight
        })
    readonly property bool hovered: hover.hovered && phase !== "out"
    onHoveredChanged: host.updateHover()

    readonly property real neckWidth: reduced ? 0 : 18 * k * Geometry.clamp(tether.value, 0, 1)
    readonly property var gooRect: ({
            on: !reduced,
            x: vl,
            y: -40,
            w: vw,
            h: bodyHeight * s.value + 40,
            r: bodyRadius * s.value
        })
    readonly property string gooNeck: Geometry.path(anchor, {
        l: vl,
        r: vl + vw,
        t: 0,
        b: bodyHeight * s.value
    }, neckWidth, 0, 48)

    x: drawX
    width: w
    height: bodyHeight
    scale: s.value
    transformOrigin: side === "r" ? Item.TopLeft : Item.TopRight
    opacity: fade
    enabled: phase !== "out"

    // Back behind the edge (its time ran out, or dropEar).
    function exit() {
        if (now || frozen) {
            host.removeEar(ear, false);
            return;
        }
        if (phase === "out")
            return;
        phase = "out";
        ink.target = 0;
        tether.target = 1;
        if (reduced)
            fade = 0;
        clock.running = true;
    }

    // Dev frames (isladevbubble earPose), the mock's frozen ear: "enter"
    // (offset 0.45 of the way behind the edge, scale 0.9, ink 0.3, tether
    // 0.75) or "exit" (0.35, 0.9, 0.3, 0.8).
    function freeze(pose) {
        frozen = true;
        clock.running = false;
        if (pose === "exit")
            phase = "out";
        const at = pose === "exit" ? [0.35, 0.9, 0.3, 0.8] : [0.45, 0.9, 0.3, 0.75];
        const springs = [o, s, ink, tether];
        for (let i = 0; i < springs.length; i++) {
            springs[i].snap();
            springs[i].value = i === 0 ? hiddenAt * at[0] : at[i];
        }
    }

    Component.onCompleted: {
        if (reduced) {
            tether.target = 0;
            tether.snap();
            ink.target = 1;
            fade = 1;
        }
        Qt.callLater(() => ear.started = true);
        clock.running = true;
    }

    Behavior on fade {
        NumberAnimation {
            duration: 140
        }
    }

    // The entry's steps, the hold count and the exit's end.
    FrameAnimation {
        id: clock

        property real t: 0

        onTriggered: {
            const e = ear;
            t += frameTime * 1000;
            if (e.phase === "in") {
                if (t > 60)
                    e.tether.target = 0;
                if (t > 100)
                    e.ink.target = 1;
                if (t > 520)
                    e.phase = "hold";
            } else if (e.phase === "hold") {
                if (!e.hovered && !e.entry.ring)
                    e.held += frameTime * 1000;
                if (e.held >= 4000)
                    e.deck.bubbles.dropEar(e.key);
            } else if (e.reduced ? e.fade < 0.01 : e.o.value <= e.hiddenAt + 3) {
                running = false;
                e.host.removeEar(e, true);
            }
        }
    }

    BubbleBody {
        anchors.fill: parent
        innerLeft: ear.side === "r"
        bottomRadius: ear.bodyRadius

        EarContent {
            id: row

            anchors.verticalCenter: parent.verticalCenter
            x: ear.padStart
            entry: ear.entry
            opacity: Geometry.clamp(ear.ink.value, 0, 1)
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: ear.host.clickEar(ear)
        }
    }

    HoverHandler {
        id: hover
    }

    Accessible.role: Accessible.Button
    Accessible.name: "Arrived: " + (ear.entry.title || "")
}
