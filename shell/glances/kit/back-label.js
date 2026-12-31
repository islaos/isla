// The back chevron's label for a head inside a glance card: the card's backLabel ("Back to panel", "Back to Control center").
.pragma library

// Walks up from `item` to the GlanceCard it sits in (the first parent
// with a `backLabel`), so a head reads where its card returns to without
// every card passing it down. Read inside a binding, it follows changes.
function of(item) {
    for (let p = item; p; p = p.parent)
        if (typeof p.backLabel === "string" && p.fromPanel !== undefined) return p.backLabel;
    return qsTrId("glances.backLabel.backToPanel");
}
