// What closes the overview or moves it: a pairing card, a monitor going away, Hyprland's toggle event and window changes.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.services.modal

Scope {
    id: events

    // The overview singleton this follows.
    required property var ov

    // A pairing card or the countdown wins, and so does a view a bind
    // opens on an island (the launcher, the Control center): the overview
    // closes under it, and that view gets the keyboard.
    Connections {
        target: Modal

        function onUpChanged() {
            if (Modal.up)
                events.ov.close();
        }

        function onIslandKeys() {
            events.ov.close();
        }
    }

    // A monitor going away closes it and drops the grid at once,
    // whatever order its overlay window is torn down in.
    Connections {
        target: Quickshell
        enabled: events.ov.screens.length > 0

        function onScreensChanged() {
            const now = Quickshell.screens.map(s => s.name);
            if (events.ov.screens.some(n => !now.includes(n))) {
                events.ov.close();
                events.ov.clear();
            }
        }
    }

    // Super+grave's event; and, while it shows, windows opening, closing
    // or moving: their places are read again (one request, on the event).
    Connections {
        target: Hyprland

        function onRawEvent(event) {
            if (event.name === "custom" && event.data === "isla-overview toggle") // i18n: not text
                events.ov.toggle();
            else if (events.ov.shown && ["openwindow", "closewindow", "movewindowv2", "changefloatingmode", "fullscreen"].includes(event.name))
                events.ov.scheduleRefresh();
        }
    }
}
