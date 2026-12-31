pragma ComponentBehavior: Bound

// The quick actions card under the pill or a bubble: a black list of a glance's actions, joined by a concave neck.
import QtQuick
import qs.glances
import qs.ui
import "quick-actions.js" as Data
import "../../services/i18n/fill.js" as Fill

// SPEC 4.4 (mock src/engine/menu.js, engine.css .f-qa). The rows are the
// def's actions(entry) plus "Pop out as bubble" (a bubbleable glance on
// the pill) or "Return to island" (on a bubble), each run as
// run(deck, entry); `keep` rows flash and leave the card open. The card
// (min 220 wide, radius 20, padding 4 6 6, a 30 px dim head) springs from
// scale 0.86 in 340 ms with a back-out after 40 ms, the neck (40 x 12)
// unrolls in 260 ms OutCubic; both leave in 180 ms InQuad. Keyboard:
// arrows move, Enter runs, Esc closes; opened by key, the first row has
// the focus. `maskItems` (card and neck) feed the window's input mask.
Item {
    id: qa

    required property var deck
    required property Item shape
    readonly property IslaShape pill: shape as IslaShape

    readonly property var menu: deck.menu
    readonly property bool open: menu.open
    readonly property var maskItems: body.visible ? [body.card, body.neck] : []

    // What the card shows, kept while it fades out.
    property var entry: null
    property string target: "pill"
    readonly property var def: entry ? Glances.def(entry.id) : null
    // Bumped after a `keep` row runs: the def's head and rows are asked
    // again (a toggle's label and glyph change in place).
    property int revision: 0
    readonly property var head: revision >= 0 && def ? Data.headOf(def, entry) : ({})
    readonly property var rows: revision >= 0 && def ? Data.rowsOf(deck, def, entry, target) : []
    property int focusIndex: -1
    property int flashIndex: -1

    // The point the card hangs from: under the bubble's body, else the
    // pill's bottom centre.
    function anchorOf() {
        const b = deck.bubbles;
        if (target === "bubble" && typeof b.rectOf === "function") {
            const r = b.rectOf(menu.key || (entry ? entry.key : ""));
            if (r)
                return Qt.point(r.x + r.w / 2, r.y + r.h);
        }
        return Qt.point(pill.x + pill.shoulder + pill.bodyWidth / 2, pill.bodyHeight);
    }

    function run(i) {
        const a = rows[i];
        if (!a)
            return;
        const e = entry;
        if (!a.keep)
            menu.hide();
        a.run(deck, e);
        if (a.keep) {
            revision++;
            flashIndex = i;
            flash.restart();
        }
    }

    function keyPressed(event) {
        const n = rows.length;
        if (event.key === Qt.Key_Down || event.key === Qt.Key_Up) {
            const dir = event.key === Qt.Key_Down ? 1 : -1;
            focusIndex = focusIndex < 0 ? (dir > 0 ? 0 : n - 1) : (focusIndex + dir + n) % n;
        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space)
            run(focusIndex);
        else if (event.key === Qt.Key_Escape)
            deck.pressEscape();
        else
            return;
        event.accepted = true;
    }

    onOpenChanged: {
        if (!open)
            return;
        entry = menu.entry();
        target = menu.target;
        focusIndex = menu.how === "key" ? 0 : -1;
        if (def)
            deck.say(Fill.fill(qsTrId("pill.quickActions.actionsNItemS", rows.length), [def.label]));
        Qt.callLater(() => body.card.forceActiveFocus());
    }

    Timer {
        id: flash

        interval: 220
        onTriggered: qa.flashIndex = -1
    }

    QuickActionsBody {
        id: body

        qa: qa
    }
}
