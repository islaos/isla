// The deck's quick actions card: which glance or bubble it is open on, and whether the keyboard opened it.
import QtQuick

// SPEC 4.4: `key` is the entry (or bubble) the card belongs to, `target`
// "pill" or "bubble", `how` "key" (Shift+F10, Menu, IPC: the first row
// takes the focus) or "pointer" (right click). Drawn by
// shell/pill/menu/QuickActions.
QtObject {
    id: menu

    required property var deck

    property bool hovered: false

    property string key: ""
    property string target: "pill"
    property string how: "key"
    readonly property bool open: key !== ""

    function show(entryKey, where, by) {
        if (!entryKey || deck.edit.on)
            return;
        if ((where ?? "pill") === "pill" && !hasRows(entryKey))
            return;
        menu.target = where ?? "pill";
        menu.how = by ?? "key";
        menu.key = entryKey;
    }

    // The pill's card has something to list: the glance's actions, or Pop
    // out as bubble (QuickActions.rowsOf). A bubble's card always has
    // Return to island.
    function hasRows(entryKey) {
        const e = deck.entries.find(x => x.key === entryKey);
        const d = e ? deck.defOf(e) : null;
        if (!d)
            return true;
        const b = deck.bubbles;
        return d.actions(e).length > 0 || (d.bubbleable && (typeof b.canBubble !== "function" || b.canBubble(e.key)));
    }

    function hide() {
        key = "";
        hovered = false;
    }

    // The entry the card is about: the carousel's, or the bubble's
    // { key, id, side }.
    function entry() {
        if (key === "")
            return null;
        const list = target === "bubble" ? deck.bubbles.list : deck.entries;
        return list.find(e => e.key === key) ?? null;
    }
}
