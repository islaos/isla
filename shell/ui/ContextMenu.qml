// A right-click menu drawn inside the island, with one submenu level: the Desk's menus, the web apps' page menu.
import QtQuick
import qs.services.state
import qs.ui.menu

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
    // The panels' scale (MenuPanel.zoom): a web app's page zoom.
    property real zoom: 1

    signal closed

    MenuKeys {
        id: keys

        menu: menu
        main: main
        sub: sub
    }

    // Shows `list` with its top-left corner at (px, py) in the host. One
    // that would overflow the bottom opens upward from the pointer instead
    // (a right click in a composer near the page's foot), and either way
    // it is pulled back inside the host.
    function popup(px, py, list) {
        items = list;
        closeSub();
        main.current = -1;
        const edge = main.px(8);
        const tall = main.rowY(list.length) + main.px(6);
        const bottom = height - main.px(14);
        main.x = Math.max(edge, Math.min(px, width - main.width - edge));
        main.y = py + tall <= bottom ? py : py - tall >= edge ? py - tall : Math.max(edge, bottom - tall);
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
        const right = main.x + main.width - main.px(4);
        sub.x = right + sub.width <= width - main.px(8) ? right : main.x - sub.width + main.px(4);
        sub.y = Math.max(main.px(8), Math.min(main.y + main.rowY(i) - main.px(6), height - sub.height - main.px(8)));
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
    visible: opacity > 0
    opacity: open ? 1 : 0
    z: 60

    Behavior on opacity {
        NumberAnimation {
            duration: Theme.reducedMotion ? 0 : menu.open ? 120 : 80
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

        Keys.onPressed: event => event.accepted = keys.handle(event)

        PopPanel {
            id: main

            zoom: menu.zoom
            shown: menu.open
            width: main.px(menu.panelWidth)
            items: menu.items
            // Moving along an open submenu's row keeps its rows and selection.
            onEntered: i => {
                if (i !== menu.subFor)
                    menu.openSub(i);
            }
            onTriggered: i => menu.trigger(main, i)
        }

        PopPanel {
            id: sub

            zoom: menu.zoom
            shown: menu.open
            width: sub.px(menu.panelWidth)
            visible: menu.subFor >= 0 && items.length > 0
            onTriggered: i => menu.trigger(sub, i)
        }
    }
}
