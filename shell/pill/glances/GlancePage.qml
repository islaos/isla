pragma ComponentBehavior: Bound

// One page of the glance pager: a glance's row, laid out by its signed distance from the deck's position.
import QtQuick
import QtQuick.Effects
import qs.glances
import qs.glances.kit
import qs.services.state

// At signed distance d from the position (SPEC 4.1): slides d * travel
// (0.6 pill widths), shrinks to 0.9, blurs up to 6 px and fades 1 - |d|.
// Reduced motion fades in place, gone by the halfway point. During a far
// jump the outgoing page fades out and the incoming one in, in place.
Item {
    id: page

    required property var deck
    property var entry: null
    property string screenName
    // Pixels a page slides per glance of distance.
    property real travel: 0

    readonly property int pageIndex: entry ? deck.indexOf(entry.key) : -1
    readonly property real d: pageIndex - deck.pos.value
    readonly property real ad: Math.abs(d)
    readonly property bool isCurrent: pageIndex === deck.index
    readonly property GlanceRow row: loader.item as GlanceRow
    readonly property real rowWidth: row ? row.implicitWidth : 120
    readonly property real rowHeight: row ? row.implicitHeight : 32
    readonly property real rowRadius: row ? row.radius : 16
    readonly property real slideOpacity: Theme.reducedMotion ? Math.max(0, Math.min(1, 1 - 2 * ad)) : Math.max(0, Math.min(1, 1 - ad))
    readonly property real blurPx: Theme.reducedMotion || deck.jumping ? 0 : Math.max(0, Math.min(6, (ad - 0.2) * 7))
    property real fadeOpacity: isCurrent ? 1 : 0

    y: Math.round(((parent ? parent.height : 0) - height) / 2)
    x: Math.round(((parent ? parent.width : 0) - width) / 2 + (Theme.reducedMotion || deck.jumping ? 0 : d * travel))
    width: rowWidth
    height: rowHeight
    opacity: deck.jumping ? fadeOpacity : slideOpacity
    scale: Theme.reducedMotion || deck.jumping ? 1 : 1 - Math.min(ad, 1) * 0.1
    visible: opacity > 0.001
    enabled: ad < 0.5 && !deck.jumping || isCurrent
    z: 100 - Math.round(ad * 10)

    Behavior on fadeOpacity {
        enabled: page.deck.jumping
        NumberAnimation {
            duration: page.deck.jumpDuration
            easing.type: Easing.OutCubic
        }
    }

    Loader {
        id: loader

        readonly property var def: page.entry ? Glances.def(page.entry.id) : null

        anchors.fill: parent
        sourceComponent: def ? def.row : null
        onLoaded: {
            item.deck = Qt.binding(() => page.deck);
            item.entry = Qt.binding(() => page.entry);
            item.screenName = Qt.binding(() => page.screenName);
            item.settled = Qt.binding(() => page.isCurrent && !page.deck.moving);
        }
    }

    layer.enabled: blurPx > 0.05 && visible
    layer.effect: MultiEffect {
        blurEnabled: true
        // CSS blur(px) is a gaussian deviation; MultiEffect's blurMax is a
        // kernel radius, about three deviations for the same look.
        blurMax: 18
        blur: page.blurPx / 6
    }
}
