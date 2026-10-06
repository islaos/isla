// The deck's bubbles: up to two glances detached beside the pill, the card one has open, and the ears.
import QtQuick

// SPEC 2.3 and 2.5. `list` holds { key, id, side } (right first, then
// left); a bubbled glance leaves the carousel (`names`). `cardKey` is the
// bubble grown into its card, "" when none. `ears` holds the arrival cues
// hanging beside the island while it is busy. Slice D draws them
// (shell/pill/bubbles) and fills in the motion.
QtObject {
    required property var deck

    // The pointer is over a bubble or an ear.
    property bool hovered: false

    property var list: []
    property string cardKey: ""
    property var ears: []
    readonly property var names: list.map(b => b.id)

    function has(key) {
        return list.some(b => b.key === key);
    }

    // Detaches the entry `key` into a bubble; false when refused (not
    // bubbleable, two bubbles already).
    function detach(key) {
        return false;
    }

    // Puts the bubble `key` back in the carousel at its place.
    function merge(key) {}

    // Grows the bubble `key` into its card, in place.
    function openCard(key) {}

    function closeCard() {
        cardKey = "";
    }

    // An arrival while the island is busy: { key, glyph, icon, title,
    // ring (a ringing call keeps it), open: function }.
    function ear(entry) {}

    function dropEar(key) {}

    // Bubble and ear geometry for frame traces.
    function trace() {
        return [];
    }
}
