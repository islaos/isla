pragma ComponentBehavior: Bound

// Home's row: the resting pill crossfading into its upper layer (expanded or workspace flash) as the deck wakes.
import QtQuick
import QtQuick.Effects
import qs.glances.kit
import qs.services.state
import qs.services.system

// Three layers in one page (gestures SPEC 2.1, the mock's paintForm):
// `rest` (minimal, or today's full pill with workspaces on), and the
// upper layers `expanded` and `flash`, one of them chosen by deck.upper.
// deck.awake (a spring, 0 to 1) crossfades rest into the upper one: rest
// is gone by 0.6, the upper one appears from 0.25, both blurring up to
// 6 px, the upper one scaling from 0.94; the width is lerp(rest, upper,
// awake), continuous at any frame. Swapping the two upper layers fades
// them in place for 220 ms. Under reduced motion the springs snap, so
// every layer fades 140 ms in place with no blur or scale.
GlanceRow {
    id: row

    readonly property real awake: deck ? Math.max(0, Math.min(1.2, deck.awake.value)) : 0
    readonly property string upper: deck ? deck.upper : "expanded"
    readonly property var monitor: deck ? deck.monitor : null
    // Music in the rest pill: something plays and Media is not bubbled.
    // Game mode's minimal pill has no music slots and no workspace strip.
    readonly property bool media: Media.playing && !IslaState.gameMode && !(deck && deck.bubbles.names.includes("media"))
    readonly property real inK: Math.max(0, Math.min(1, (awake - 0.25) / 0.75))
    readonly property real outK: Math.max(0, Math.min(1, 1 - awake / 0.6))
    readonly property Item restForm: IslaState.workspaces && !IslaState.wsNumber && !IslaState.gameMode ? full : minimal
    readonly property Item upperForm: upper === "flash" ? flash : expanded
    // A 220 ms crossfade between the two upper layers is running.
    property bool swapping: false

    readonly property real restW: Math.ceil(restForm.implicitWidth)
    readonly property real upperW: Math.ceil(upperForm.implicitWidth)

    implicitWidth: restW + (upperW - restW) * awake
    implicitHeight: 32

    onUpperChanged: {
        if (awake > 0.05) {
            swapping = true;
            swapEnd.restart();
        }
    }

    Timer {
        id: swapEnd

        interval: 260
        onTriggered: row.swapping = false
    }

    Layer {
        level: row.restForm === minimal ? row.outK : 0

        RestForm {
            id: minimal

            monitor: row.monitor
            media: row.media
        }
    }

    Layer {
        level: row.restForm === full ? row.outK : 0

        FullRest {
            id: full

            monitor: row.monitor
            media: row.media
        }
    }

    Layer {
        upperLayer: true
        level: row.upper === "expanded" ? row.inK : 0

        ExpandedForm {
            id: expanded

            monitor: row.monitor
        }
    }

    Layer {
        upperLayer: true
        level: row.upper === "flash" ? row.inK : 0

        Row {
            id: flash

            leftPadding: 8
            rightPadding: 16
            spacing: 14
            height: 32

            WorkspaceStrip {
                anchors.verticalCenter: parent.verticalCenter
                monitor: row.monitor
            }

            ClockText {}
        }
    }

    // One form, centred, at `level` (0 hidden, 1 shown): eased opacity,
    // blur while between, the upper layers scaling from 0.94. Reduced
    // motion shows it from level 0.5 and fades 140 ms.
    component Layer: Item {
        id: lay

        property real level: 0
        property bool upperLayer: false
        readonly property real shown: Theme.reducedMotion ? (level >= 0.5 ? 1 : 0) : level
        default property alias form: holder.data

        anchors.centerIn: parent
        width: holder.childrenRect.width
        height: 32
        opacity: shown * shown * (3 - 2 * shown)
        visible: opacity > 0.001
        enabled: level >= 0.5
        scale: upperLayer && !Theme.reducedMotion ? 0.94 + 0.06 * level : 1
        layer.enabled: !Theme.reducedMotion && opacity > 0.01 && opacity < 0.98
        layer.effect: MultiEffect {
            blurEnabled: true
            blurMax: 6
            blur: 1 - lay.level
        }

        Behavior on opacity {
            enabled: row.swapping || Theme.reducedMotion
            NumberAnimation {
                duration: Theme.reducedMotion ? 140 : 220
                easing.type: Easing.OutCubic
            }
        }

        Item {
            id: holder

            anchors.fill: parent
        }
    }
}
