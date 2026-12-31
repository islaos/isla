// The deck's bubbles: up to two glances detached beside the pill, the card one has open, and the ears.
import QtQuick
import qs.pill.deck.bubble
import qs.services.island

// SPEC 2.3 and 2.5. `list` holds { key, id, side, from } (right first,
// then left; `from` "pull" or "edge", where it buds from); a bubbled glance
// leaves the carousel (`names`). `cardKey` is the bubble grown into its
// card, "" when none. `ears` holds the arrival cues hanging beside the
// island while it is busy. BubbleLayer (shell/pill/bubbles) registers as
// `layer` and draws them; this object only holds the state.
//
// The pill's drag down (GlancePager input) writes `pullKey`, `pullDx` and
// `pullDy` while it pulls and calls pullEnd() on release.
QtObject {
    id: state

    required property var deck

    // The pointer is over a bubble or an ear.
    property bool hovered: false
    // The pairing card is over the island (pairing/): the bubbles tuck
    // away and none grows into its card.
    property bool covered: false

    property var list: []
    property string cardKey: ""
    property var ears: []
    readonly property var names: list.map(b => b.id)

    // The glance being pulled down out of the pill, and the pull.
    property string pullKey: ""
    property real pullDx: 0
    property real pullDy: 0

    // The drawing (BubbleLayer): rects for rectOf() and trace().
    property var layer: null

    readonly property int max: 2
    readonly property int pinAt: 36

    // An ear went back behind the island: it swells 2 to 3 px.
    signal swallowed

    // A 260 ms crossfade on this monitor only (never mirrored by sync).
    function jumpHere(key) {
        if ("localMove" in deck)
            deck.localMove = true;
        deck.jumpTo(key, 260);
    }

    function has(key) {
        return list.some(b => b.key === key);
    }

    function find(key) {
        return list.find(b => b.key === key) ?? null;
    }

    function labelOf(key) {
        const b = find(key);
        return deck.labelOf(b ?? deck.entryAt(deck.indexOf(key)));
    }

    // Why `key` cannot become a bubble, "" when it can.
    function reason(key) {
        const e = deck.entryAt(deck.indexOf(key));
        const d = deck.defOf(e);
        if (!e || !d || !d.bubbleable || (e.kind !== "glance" && e.kind !== "live"))
            return qsTrId("pill.bubbleState.cantBecomeABubble").arg(d ? d.label : key);
        if (has(key))
            return qsTrId("pill.bubbleState.alreadyInABubble");
        if (list.length >= max)
            return qsTrId("pill.bubbleState.alreadyNBubbleSReturn", max);
        return "";
    }

    function canBubble(key) {
        return reason(key) === "";
    }

    // Moves between the carousel and the bubbles (bubble/BubbleMoves).
    readonly property BubbleMoves moves: BubbleMoves {
        bubbles: state
    }
    function detach(key, how) {
        return moves.detach(key, how);
    }
    function pullEnd(cancelled) {
        return moves.pullEnd(cancelled);
    }
    function merge(key, opening) {
        moves.merge(key, opening);
    }
    function openOnIsland(key) {
        moves.openOnIsland(key);
    }

    // Announces why `key` was refused (the pill's own stretch is the motion).
    function refuse(key) {
        deck.say(reason(key));
    }

    // Grows the bubble `key` into its card, in place (never over an open
    // island view). Opening the other bubble closes the first.
    function openCard(key) {
        if (!has(key) || deck.openView !== "" || deck.appOpen || covered || cardKey === key)
            return;
        deck.menu.hide();
        cardKey = key;
        deck.say(qsTrId("pill.bubbleState.openInBubble").arg(labelOf(key)));
    }

    function closeCard() {
        if (cardKey === "")
            return;
        const key = cardKey;
        cardKey = "";
        deck.say(qsTrId("pill.bubbleState.bubble").arg(labelOf(key)));
    }

    // An arrival while the island is busy: { key, glyph, icon, title, ring
    // (kept until dropEar), open: function }. A known key is updated.
    function ear(entry) {
        if (!entry || !entry.key)
            return;
        const i = ears.findIndex(x => x.key === entry.key);
        const next = ears.slice();
        if (i >= 0)
            next[i] = entry;
        else
            next.push(entry);
        ears = next;
    }

    // Sends the ear `key` back behind the island.
    function dropEar(key) {
        ears = ears.filter(x => x.key !== key);
    }

    // The current rect of the bubble `key` in window coordinates
    // ({ x, y, w, h }), or null.
    function rectOf(key) {
        return layer ? layer.rectOf(key) : null;
    }

    // Bubble and ear geometry for frame traces.
    function trace() {
        return layer ? layer.trace() : [];
    }

    // A bubbled glance whose def became unavailable (a call that ended, a
    // player that stopped) leaves its bubble. One tick later: `list` feeds
    // the composition this reacts to, so writing it here would loop.
    function dropGone() {
        const gone = list.filter(b => !deck.defOf(b) || !deck.defOf(b).available);
        if (gone.length === 0)
            return;
        if (gone.some(b => b.key === cardKey))
            cardKey = "";
        list = list.filter(b => !gone.includes(b));
    }

    readonly property Connections lives: Connections {
        target: state.deck.carousel

        function onComposedChanged() {
            Qt.callLater(state.dropGone);
        }
    }
}
