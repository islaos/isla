// What one glance is: its name, row, bubble mini, card, quick actions and carousel flags.
import QtQuick

// One kind of glance, defined once for every monitor; each island's Deck
// keeps its own entries and position. A glance directory under
// shell/glances/ declares one of these (e.g. TimerGlance.qml) and lists it
// in Glances.defs.
//
// The pill shows `row` (a GlanceRow), a bubble shows `mini` (an Item 32 px
// tall with an implicit width), and a click opens `card` (a GlanceCard),
// on the island or grown in place from the bubble.
QtObject {
    // Stable id (QML reserves `id`, hence `name`): the carousel order and
    // hidden list name it; temporary glances use their kind
    // ("notification", "peek", "ring", "timerdone"), and Pending is
    // "pending".
    property string name
    // UI name: the quick actions head, edit chips, the screen reader.
    property string label
    property string glyph
    property bool bubbleable: true
    // Edit mode's eye; Home cannot be hidden.
    property bool hideable: true
    // False: the carousel skips it (no provider, nothing to show).
    property bool available: true
    // Above 0: a live activity at the front of the carousel, ordered by
    // rank (call 30, meeting 20, a running timer 10),
    // and the rest target.
    property int liveRank: 0
    // The idle return never fires while it is on screen (a running or
    // ringing timer).
    property bool busyGuard: false
    // Something waits on it (a meeting room that would open by itself
    // over an open view): its pager dot shows the accent.
    property bool attention: false
    property Component row: null
    property Component mini: null
    // Home's hub tile, when it says more than the bubble (the System
    // glance's temperature); null shows `mini` there too.
    property Component hub: null
    property Component card: null
    // Its module in the expanded Home, 32 tall with an implicit width; a
    // glance with none is not offered there. Read from plugin glances only.
    property Component expanded: null
    // Its chip in the resting pill, before the clock, at most 20 tall, while
    // `resting`. Read from plugin glances only.
    property Component rest: null
    property bool resting: true
    // Home's widget: its sizes ("S", "Wide", "Large"), the columns Wide
    // spans (2 or 4) and its content, given `size`. Without `widget` the
    // S and Wide forms are made from `hub` or `mini` and hubText().
    property var sizes: ["S", "Wide"] // i18n: not text
    property int wideColumns: 2
    property Component widget: null

    // Quick action rows for `entry` (the carousel entry, or a bubble's):
    // [{ label, glyph, keep, run }]. `keep` rows (toggles, steppers) keep
    // the card open and flash; the others close it.
    function actions(entry) {
        return [];
    }

    // A custom click (or Enter) on the glance; true when handled, else
    // the deck opens `card`. `how` is "click" (the pointer) or "key"
    // (glanceOpen, Enter); a menu opened by key focuses its first row.
    function activate(deck, entry, how) {
        return false;
    }

    // The same for a click on its bubble, which otherwise grows into the
    // card in place.
    function activateBubble(deck, entry) {
        return false;
    }

    // A few words beside the mini on Home's hub tile, when the mini alone
    // says too little (the Calendar's next event); "" for none.
    function hubText(entry) {
        return "";
    }
}
