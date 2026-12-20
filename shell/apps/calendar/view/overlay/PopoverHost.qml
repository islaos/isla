pragma ComponentBehavior: Bound

// Popovers 6 px under their anchor (clamped 10 from the edges), and the event menu where a right click landed.
import QtQuick
import qs.apps.calendar.accounts
import qs.apps.calendar.compose
import qs.apps.calendar.view.jump
import qs.apps.calendar.view.kit
import qs.services.state

// Fills the view, so positions in it are positions in the view.
Item {
    id: host

    required property var view
    readonly property Item item: popover.item as Item

    signal accountsNavigate(string target, string accountId)

    // Where the popover sits: under its anchor, aligned left or right, inside a 10 px margin.
    function place(w) {
        const anchor = view.popoverAnchor;
        if (!anchor)
            return Qt.point(10, 52);
        const p = anchor.mapToItem(host, 0, anchor.height);
        const x = view.popoverAlign === "right" ? p.x + anchor.width - w : p.x;
        return Qt.point(Math.round(Math.max(10, Math.min(width - 10 - w, x))), Math.round(p.y + 6));
    }

    // Where a right click landed: the event menu's anchor.
    Item {
        id: menuPoint

        width: 1
        height: 0
    }
    Connections {
        target: host.view

        function onMenuRequested(ev, item, x, y) {
            host.view.closePopover();
            const p = item.mapToItem(host, x, y);
            menuPoint.x = p.x;
            menuPoint.y = p.y - 6;
            host.view.openPopover("event", menuPoint, "left");
        }
    }

    // Clicks outside an open popover close it (the anchor toggles it itself).
    MouseArea {
        anchors.fill: parent
        visible: popover.item !== null && host.view.sheet === ""
        onPressed: mouse => {
            const a = host.view.popoverAnchor;
            const p = a ? a.mapFromItem(host, mouse.x, mouse.y) : null;
            mouse.accepted = !(p && a.contains(p));
            if (mouse.accepted)
                host.view.closePopover();
        }
    }

    Loader {
        id: popover

        readonly property point at: host.place(host.item ? host.item.implicitWidth : 0)

        x: at.x
        y: at.y
        width: host.item ? host.item.implicitWidth : 0
        height: host.item ? Math.min(host.item.implicitHeight, host.height - y - 10) : 0
        sourceComponent: ({
                jump: jump,
                calendars: calendars,
                picker: picker,
                event: eventMenu
            })[host.view.popover] || null
        transformOrigin: host.view.popoverAlign === "right" ? Item.TopRight : Item.TopLeft
        onLoaded: if (!Theme.reducedMotion)
            pop.restart()

        ParallelAnimation {
            id: pop

            NumberAnimation {
                target: popover
                property: "scale"
                from: 0.96
                to: 1
                duration: 160
                easing.type: Easing.OutCubic
            }
            NumberAnimation {
                target: popover
                property: "opacity"
                from: 0
                to: 1
                duration: 160
                easing.type: Easing.OutCubic
            }
        }
    }

    Component {
        id: jump

        JumpPopover {
            view: host.view
        }
    }
    Component {
        id: calendars

        AccountsPanel {
            view: host.view
            panelWidth: 360
            onDone: host.view.closePopover()
            onNavigate: (target, accountId) => host.accountsNavigate(target, accountId)
        }
    }
    Component {
        id: eventMenu

        EventMenu {
            view: host.view
        }
    }
    Component {
        id: picker

        AccountCalendarPicker {
            view: host.view
        }
    }
}
