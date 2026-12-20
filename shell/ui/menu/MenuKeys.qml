// The keyboard of a ContextMenu: Up, Down, Left, Right, Return and Escape, and the moves they make between its two panels.
import QtQuick

QtObject {
    id: keys

    required property var menu
    required property var main
    required property var sub

    // True while the keyboard is on a submenu row.
    function inSub() {
        return menu.subFor >= 0 && sub.current >= 0;
    }

    // Escape: closes the submenu first, then the menu.
    function back() {
        if (menu.subFor >= 0)
            menu.closeSub();
        else
            menu.close();
    }

    // Right: opens the current main row's submenu on its first row.
    function enterSub() {
        if (!inSub() && main.current >= 0 && menu.items[main.current].sub) {
            menu.openSub(main.current);
            sub.step(1);
        }
    }

    // Left: back from the submenu to the main panel.
    function leaveSub() {
        if (inSub()) {
            sub.current = -1;
            menu.closeSub();
        }
    }

    // Return, Enter or Space: triggers the panel's current row.
    function activate(panel) {
        if (panel.current >= 0)
            menu.trigger(panel, panel.current);
    }

    // Handles one key press; false when it is none of these.
    function handle(event) {
        const panel = inSub() ? sub : main;
        switch (event.key) {
        case Qt.Key_Escape:
            back();
            break;
        case Qt.Key_Up:
            panel.step(-1);
            break;
        case Qt.Key_Down:
            panel.step(1);
            break;
        case Qt.Key_Right:
            enterSub();
            break;
        case Qt.Key_Left:
            leaveSub();
            break;
        case Qt.Key_Return:
        case Qt.Key_Enter:
        case Qt.Key_Space:
            activate(panel);
            break;
        default:
            return false;
        }
        return true;
    }
}
