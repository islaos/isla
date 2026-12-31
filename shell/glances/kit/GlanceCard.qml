// Base of every glance card: the full view a click opens, on the island or grown from a bubble.
import QtQuick

// One component serves both places: the island's open view
// (GlanceCardView) and a bubble grown in place into its card. Content
// reveals with staggered Reveals keyed on `shown`: the head at 60 ms, each
// next section 40 ms later. Width 420 (a notification 440); the height is
// the content's.
Item {
    property var deck: null
    property var entry: null
    property string screenName
    property bool shown: false
    property bool inBubble: false
    // Opened from the panel or the Control center: closing goes back
    // there, and a head's back chevron reads `backLabel` (DeckPanel's:
    // "Back to panel", "Back to Control center"; BackLabel.of finds it).
    property bool fromPanel: false
    property string backLabel: qsTrId("glances.glanceCard.backToPanel")
    property real radius: 34

    // The card's own close (its chevron, an action that ends it).
    signal closeRequested

    implicitWidth: 420
}
