// What the switcher listens to: Modal (a card or view ends it), Hyprland's custom events and window list, and the monitor going away.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.services.modal
import "../switcher.js" as Order

QtObject {
    id: links

    // The Switcher singleton (passed in: it imports this folder).
    required property var owner

    // A window closed while armed: it leaves the list, the selection stays
    // on the same window when it can.
    function prune() {
        const live = Hyprland.toplevels.values;
        const keep = owner.windows.filter(t => t && live.includes(t));
        if (keep.length === owner.windows.length)
            return;
        const was = owner.current;
        owner.windows = keep;
        owner.groups = Order.groups(keep);
        const i = keep.indexOf(was);
        owner.selected = i >= 0 ? i : Math.min(owner.selected, keep.length - 1);
        if (keep.length === 0)
            owner.cancel();
    }

    function command(name) {
        if (name === "next")
            owner.step(1);
        else if (name === "prev")
            owner.step(-1);
        else if (name === "commit")
            owner.commit();
        else if (name === "cancel")
            owner.cancel();
    }

    // A pairing card, the countdown or a polkit request arriving while it
    // shows, or a view a bind opens on an island: it ends, and the card or
    // view takes the keyboard once the overlay has let it go.
    property Connections modal: Connections {
        target: Modal

        function onUpChanged() {
            if (Modal.up)
                links.owner.cancel();
        }

        function onIslandKeys() {
            links.owner.cancel();
        }
    }

    property Connections events: Connections {
        target: Hyprland

        function onRawEvent(event) {
            if (event.name === "custom" && event.data.startsWith("isla-switcher ")) // i18n: not text
                links.command(event.data.substring(14));
        }
    }

    property Connections windowList: Connections {
        target: Hyprland.toplevels
        enabled: links.owner.armed

        function onValuesChanged() {
            links.prune();
        }
    }

    // The monitor the switcher shows on went away: it ends and drops its
    // list at once, whatever order its overlay window is torn down in, so
    // no Alt+Tab steps a list nobody can see.
    property Connections screens: Connections {
        target: Quickshell
        enabled: links.owner.armed || links.owner.windows.length > 0

        function onScreensChanged() {
            if (!Quickshell.screens.some(s => s.name === links.owner.screen)) {
                links.owner.cancel();
                links.owner.clear();
            }
        }
    }
}
