pragma ComponentBehavior: Bound

// The app's overlays, innermost last: popovers 6 px under their anchor (clamped 10), sheets centred over a dim layer, the toast.
import QtQuick
import qs.apps.calendar.accounts
import qs.apps.calendar.accounts.sheet
import qs.apps.calendar.compose
import qs.apps.calendar.view.jump
import qs.services.state

// Fills the view, so positions in it are positions in the view.
Item {
    id: overlays

    required property var view
    readonly property Item popoverItem: popover.item as Item
    readonly property Item sheetItem: sheet.item as Item

    signal accountsNavigate(string target, string accountId)

    function toast(text, actionLabel, action) {
        toastBox.show(text, actionLabel, action);
    }

    // Where the popover sits: under its anchor, aligned left or right, inside a 10 px margin.
    function place(w) {
        const anchor = view.popoverAnchor;
        if (!anchor)
            return Qt.point(10, 52);
        const p = anchor.mapToItem(overlays, 0, anchor.height);
        const x = view.popoverAlign === "right" ? p.x + anchor.width - w : p.x;
        return Qt.point(Math.round(Math.max(10, Math.min(width - 10 - w, x))), Math.round(p.y + 6));
    }

    // Clicks outside an open popover close it (the anchor toggles it itself).
    MouseArea {
        anchors.fill: parent
        visible: popover.item !== null && overlays.view.sheet === ""
        onPressed: mouse => {
            const a = overlays.view.popoverAnchor;
            const p = a ? a.mapFromItem(overlays, mouse.x, mouse.y) : null;
            mouse.accepted = !(p && a.contains(p));
            if (mouse.accepted)
                overlays.view.closePopover();
        }
    }

    Loader {
        id: popover

        readonly property point at: overlays.place(overlays.popoverItem ? overlays.popoverItem.implicitWidth : 0)

        x: at.x
        y: at.y
        width: overlays.popoverItem ? overlays.popoverItem.implicitWidth : 0
        height: overlays.popoverItem ? Math.min(overlays.popoverItem.implicitHeight, overlays.height - y - 10) : 0
        sourceComponent: ({
                jump: jump,
                calendars: calendars,
                picker: picker
            })[overlays.view.popover] || null
        transformOrigin: overlays.view.popoverAlign === "right" ? Item.TopRight : Item.TopLeft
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
            view: overlays.view
        }
    }
    Component {
        id: calendars

        AccountsPanel {
            view: overlays.view
            panelWidth: 360
            onDone: overlays.view.closePopover()
            onNavigate: (target, accountId) => overlays.accountsNavigate(target, accountId)
        }
    }
    Component {
        id: picker

        AccountCalendarPicker {
            view: overlays.view
        }
    }

    // Sheets: Desk style over a dim layer; a click on the dim closes the sheet.
    Rectangle {
        anchors.fill: parent
        radius: 28
        color: Theme.scrim
        visible: sheet.item !== null

        MouseArea {
            anchors.fill: parent
            onClicked: overlays.view.closeSheet()
        }

        Loader {
            id: sheet

            anchors.centerIn: parent
            width: overlays.sheetItem ? overlays.sheetItem.implicitWidth : 0
            height: overlays.sheetItem ? Math.min(overlays.sheetItem.implicitHeight, overlays.height - 40) : 0
            sourceComponent: ({
                    "delete": deleteSheet,
                    scope: scopeSheet,
                    notify: scopeSheet,
                    disconnect: disconnectSheet
                })[overlays.view.sheet] || null
            onLoaded: overlays.sheetItem.forceActiveFocus()
        }
    }

    Component {
        id: deleteSheet

        DeleteSheet {
            view: overlays.view
        }
    }
    Component {
        id: scopeSheet

        RecurringScopeSheet {
            view: overlays.view
        }
    }
    Component {
        id: disconnectSheet

        DisconnectSheet {
            view: overlays.view
        }
    }

    AppToast {
        id: toastBox

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 54
    }
}
