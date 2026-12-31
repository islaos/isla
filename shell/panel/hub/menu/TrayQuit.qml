// Finds the Quit entry in a tray app's own menu, so the island's tray menu can offer a real Quit.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.services.system

// A tray item has no quit call of its own (the StatusNotifierItem spec has
// Activate, ContextMenu and Scroll only), so Quit runs the entry the app
// puts in its own menu: the first enabled top level row whose label starts
// with Quit, Exit or Sair (mnemonic underscores ignored). `entry` is null
// until the app's menu has loaded, or when it has no such row; then the
// app's window, if one is open, is closed (a polite exit for most apps).
Item {
    id: root

    property var item: null
    readonly property var entry: {
        const rows = opener.children ? opener.children.values : [];
        for (const row of rows)
            if (!row.isSeparator && row.enabled && /^(quit|exit|sair)\b/i.test(row.text.replace(/_/g, "")))
                return row;
        return null;
    }

    // The window Quit would close when the menu has no Quit row, else null.
    readonly property var window: item ? Windows.findWindow(Windows.namesFor([item.id, item.title, item.tooltipTitle])) : null
    readonly property bool canQuit: entry !== null || window !== null

    function quit() {
        if (entry !== null) {
            entry.triggered();
        } else if (window !== null) {
            const raw = String(window.address);
            Hyprland.dispatch('hl.dsp.window.close({ window = "address:0x' + raw.replace(/^0x/, "") + '" })'); // i18n: not text
        }
    }

    QsMenuOpener {
        id: opener

        menu: root.item && root.item.hasMenu ? root.item.menu : null
    }
}
