// Pure data helpers of the quick actions card: the head line and the action rows of a glance.
.pragma library

function headOf(d, e) {
    return typeof d.menuHead === "function"
        ? d.menuHead(e)
        : {
              glyph: d.glyph,
              text: d.label,
          };
}

// The def's actions plus "Return to island" (on a bubble) or "Pop out as bubble".
function rowsOf(deck, d, e, where) {
    const list = d.actions(e).slice();
    const b = deck.bubbles;
    if (where === "bubble")
        list.push({
            glyph: String.fromCodePoint(0xf005d),
            label: qsTrId("pill.quickActions.returnToIsland"),
            hint: "Delete", // i18n: not text
            run: (dk, en) => dk.bubbles.merge(en.key),
        });
    else if (d.bubbleable && (typeof b.canBubble !== "function" || b.canBubble(e.key)))
        list.push({
            glyph: String.fromCodePoint(0xf0403),
            label: qsTrId("pill.quickActions.popOutAsBubble"),
            hint: qsTrId("pill.quickActions.drag").arg("\u2193"),
            run: (dk, en) => dk.bubbles.detach(en.key),
        });
    return list;
}
