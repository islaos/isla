// The focus walk over the player's controls (Ctrl+Tab), cover first.
import QtQuick

QtObject {
    required property var model

    function focusables() {
        return model.mode === "player" ? [model.cover].concat(model.player.focusables()) : [];
    }

    function walk(delta) {
        const items = focusables();
        if (items.length === 0)
            return;
        const at = items.findIndex(item => item.activeFocus);
        const next = at < 0 ? (delta > 0 ? 0 : items.length - 1) : (at + delta + items.length) % items.length;
        items[next].forceActiveFocus(delta > 0 ? Qt.TabFocusReason : Qt.BacktabFocusReason);
    }

    function clearFocus() {
        const focused = focusables().some(item => item.activeFocus);
        if (focused)
            model.home.forceActiveFocus();
        return focused;
    }
}
