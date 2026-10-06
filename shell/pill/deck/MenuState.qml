// The deck's quick actions card: which glance or bubble it is open on.
import QtQuick

// SPEC 4.4: `key` is the entry (or bubble) the card belongs to, `target`
// "pill" or "bubble". Slice B draws the card (shell/pill/menu).
QtObject {
    id: menu

    required property var deck

    property bool hovered: false

    property string key: ""
    property string target: "pill"
    readonly property bool open: key !== ""

    function show(entryKey, where) {
        menu.target = where ?? "pill";
        menu.key = entryKey;
    }

    function hide() {
        key = "";
    }
}
