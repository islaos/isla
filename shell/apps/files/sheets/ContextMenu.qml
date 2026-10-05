// The Desk's menus (right click, sort, more) drawn inside the pill, with one submenu level.
import QtQuick

// The Desk's menus (right click, sort, more), drawn inside the pill: a
// native popup would be another surface under the island's focus grab.
// Fills its host; a press outside the panels closes it. One level of
// submenu (MenuPanel items with `sub`), opened by hover, Right or Return.
Item {
    id: menu

    property bool open: false
    property var items: []
    property int subFor: -1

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

    anchors.fill: parent
    visible: open
    z: 60

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        onPressed: menu.close()
        onWheel: wheel => wheel.accepted = true
    }

    FocusScope {
        id: scope

        anchors.fill: parent

        Keys.onPressed: event => {
            const inSub = menu.subFor >= 0 && sub.current >= 0;
            const panel = inSub ? sub : main;
            switch (event.key) {
            case Qt.Key_Escape:
                if (menu.subFor >= 0)
                    menu.closeSub();
                else
                    menu.close();
                break;
            case Qt.Key_Up:
                panel.step(-1);
                break;
            case Qt.Key_Down:
                panel.step(1);
                break;
            case Qt.Key_Right:
                if (!inSub && main.current >= 0 && menu.items[main.current].sub) {
                    menu.openSub(main.current);
                    sub.step(1);
                }
                break;
            case Qt.Key_Left:
                if (inSub) {
                    sub.current = -1;
                    menu.closeSub();
                }
                break;
            case Qt.Key_Return:
            case Qt.Key_Enter:
            case Qt.Key_Space:
                if (panel.current >= 0)
                    menu.trigger(panel, panel.current);
                break;
            default:
                return;
            }
            event.accepted = true;
        }

        MenuPanel {
            id: main

            items: menu.items
            onEntered: i => menu.openSub(i)
            onTriggered: i => menu.trigger(main, i)
        }

        MenuPanel {
            id: sub

            visible: menu.subFor >= 0 && items.length > 0
            onTriggered: i => menu.trigger(sub, i)
        }
    }
}
