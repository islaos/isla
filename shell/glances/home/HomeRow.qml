pragma ComponentBehavior: Bound

// Início's row: the resting pill crossfading into its upper layer (expanded or workspace flash) as the deck wakes.
import QtQuick
import QtQuick.Effects
import qs.glances.kit
import qs.services.state

// Three layers in one page (gestures SPEC 2.1): `rest`, and one upper
// layer, `expanded` or `flash`, chosen by deck.upper. deck.awake (a
// spring, 0 to 1) crossfades them: the rest layer is gone by 0.6, the upper
// one appears from 0.25, both blurring up to 6 px, the upper one scaling
// from 0.94. The width is lerp(rest, upper, awake), continuous at any frame.
GlanceRow {
    id: row

    readonly property real awake: deck ? Math.max(0, Math.min(1.2, deck.awake.value)) : 0
    readonly property string upper: deck ? deck.upper : "expanded"
    readonly property real restOpacity: Math.max(0, Math.min(1, 1 - awake / 0.6))
    readonly property real upperOpacity: Math.max(0, Math.min(1, (awake - 0.25) / 0.75))

    implicitWidth: rest.implicitWidth + (upperForm.implicitWidth - rest.implicitWidth) * awake
    implicitHeight: 32

    RestForm {
        id: rest

        anchors.centerIn: parent
        monitor: row.deck ? row.deck.monitor : null
        opacity: row.restOpacity
        visible: opacity > 0.001
        layer.enabled: !Theme.reducedMotion && opacity > 0.001 && opacity < 0.999
        layer.effect: MultiEffect {
            blurEnabled: true
            blurMax: 6
            blur: 1 - row.restOpacity
        }
    }

    UpperForm {
        id: upperForm

        anchors.centerIn: parent
        form: row.upper
        monitor: row.deck ? row.deck.monitor : null
        opacity: row.upperOpacity
        visible: opacity > 0.001
        scale: Theme.reducedMotion ? 1 : 0.94 + 0.06 * row.upperOpacity
        layer.enabled: !Theme.reducedMotion && opacity > 0.001 && opacity < 0.999
        layer.effect: MultiEffect {
            blurEnabled: true
            blurMax: 6
            blur: 1 - row.upperOpacity
        }
    }
}
