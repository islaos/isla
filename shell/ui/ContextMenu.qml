// A right-click menu drawn inside the island, with one submenu level: the Desk's menus, the web apps' page menu.
import QtQuick

// A menu drawn inside the pill (the Desk's right click, sort and more, a
// web app's page menu): a native popup would be another surface under the
// island's focus grab. Fills its host; a press outside the panels closes
// it. One level of submenu (MenuPanel items with `sub`), opened by hover,
// Right or Return.
Item {
    id: menu

    property bool open: false
    property var items: []
    property int subFor: -1
    // The panels' width: wide enough for the longest label and shortcut.
    property int panelWidth: 236

    signal closed

    // Shows `list` with its top-left corner at (px, py) in the host,
    // pulled back inside the host when it would overflow.
    function popup(px, py, list) {
        items = list;
        closeSub();
        main.current = -1;
        main.x = Math.max(8, Math.min(px, width - main.width - 8));
        main.y = Math.max(8, Math.min(py, height - main.rowY(list.length) - 14));
        open = true;
        scope.forceActiveFocus();
    }

    function close() {
        if (!open)
            return;
        open = false;
        closeSub();
        closed();
    }

    function openSub(i) {
        const item = items[i];
        if (!item || !item.sub) {
            closeSub();
            return;
        }
        subFor = i;
        main.held = i;
        sub.items = item.sub();
        sub.current = -1;
        const right = main.x + main.width - 4;
        sub.x = right + sub.width <= width - 8 ? right : main.x - sub.width + 4;
        sub.y = Math.max(8, Math.min(main.y + main.rowY(i) - 6, height - sub.height - 8));
    }

    // Lets the owner refill an open submenu when its items arrive late
    // (Open with asks the core for the apps).
    function refreshSub() {
        if (subFor >= 0 && items[subFor] && items[subFor].sub)
            sub.items = items[subFor].sub();
    }

    function closeSub() {
        subFor = -1;
        main.held = -1;
        sub.items = [];
    }

    function trigger(panel, i) {
        if (!panel.selectable(i))
            return;
        const item = panel.items[i];
        if (item.sub) {
            openSub(i);
            sub.step(1);
            return;
        }
        close();
        if (item.action)
            item.action();
    }

    // True while the keyboard is on a submenu row.
    function inSub() {
        return subFor >= 0 && sub.current >= 0;
    }

    // Escape: closes the submenu first, then the menu.
    function back() {
        if (subFor >= 0)
            closeSub();
        else
            close();
    }

    // Right: opens the current main row's submenu on its first row.
    function enterSub() {
        if (!inSub() && main.current >= 0 && items[main.current].sub) {
            openSub(main.current);
            sub.step(1);
        }
    }

    // Left: back from the submenu to the main panel.
    function leaveSub() {
        if (inSub()) {
            sub.current = -1;
            closeSub();
        }
    }

    // Return, Enter or Space: triggers the panel's current row.
    function activate(panel) {
        if (panel.current >= 0)
            trigger(panel, panel.current);
    }

    anchors.fill: parent
    visible: opacity > 0
    opacity: open ? 1 : 0
    z: 60

    Behavior on opacity {
        NumberAnimation {
            duration: menu.open ? 120 : 80
            easing.type: Easing.OutCubic
        }
    }

    MouseArea {
        anchors.fill: parent
        enabled: menu.open
        acceptedButtons: Qt.AllButtons
        onPressed: menu.close()
        onWheel: wheel => wheel.accepted = true
    }

    FocusScope {
        id: scope

        anchors.fill: parent

        Keys.onPressed: event => {
            const panel = menu.inSub() ? sub : main;
            switch (event.key) {
            case Qt.Key_Escape:
                menu.back();
                break;
            case Qt.Key_Up:
                panel.step(-1);
                break;
            case Qt.Key_Down:
                panel.step(1);
                break;
            case Qt.Key_Right:
                menu.enterSub();
                break;
            case Qt.Key_Left:
                menu.leaveSub();
                break;
            case Qt.Key_Return:
            case Qt.Key_Enter:
            case Qt.Key_Space:
                menu.activate(panel);
                break;
            default:
                return;
            }
            event.accepted = true;
        }

        MenuPanel {
            id: main

            width: menu.panelWidth
            items: menu.items
            onEntered: i => menu.openSub(i)
            onTriggered: i => menu.trigger(main, i)
        }

        MenuPanel {
            id: sub

            width: menu.panelWidth
            visible: menu.subFor >= 0 && items.length > 0
            onTriggered: i => menu.trigger(sub, i)
        }
    }
}
